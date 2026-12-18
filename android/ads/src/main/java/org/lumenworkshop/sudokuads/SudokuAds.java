package org.lumenworkshop.sudokuads;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;

import java.util.Collections;
import java.util.Set;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import com.yandex.mobile.ads.banner.BannerAdEventListener;
import com.yandex.mobile.ads.banner.BannerAdSize;
import com.yandex.mobile.ads.banner.BannerAdView;
import com.yandex.mobile.ads.common.AdError;
import com.yandex.mobile.ads.common.AdRequest;
import com.yandex.mobile.ads.common.AdRequestError;
import com.yandex.mobile.ads.common.ImpressionData;
import com.yandex.mobile.ads.common.YandexAds;
import com.yandex.mobile.ads.interstitial.InterstitialAd;
import com.yandex.mobile.ads.interstitial.InterstitialAdEventListener;
import com.yandex.mobile.ads.interstitial.InterstitialAdLoadListener;
import com.yandex.mobile.ads.interstitial.InterstitialAdLoader;
import com.yandex.mobile.ads.rewarded.Reward;
import com.yandex.mobile.ads.rewarded.RewardedAd;
import com.yandex.mobile.ads.rewarded.RewardedAdEventListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoadListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoader;

/**
 * Godot 4 Android singleton for Yandex Mobile Ads (РСЯ).
 * Nothing is loaded or requested at app startup: the SDK initializes on the first ad call.
 *
 * Godot API:
 *   signal ad_result(id: String, outcome: String)  # complete | cancel | error
 *   request_ad(kind: String, id: String)           # kind: rewarded | interstitial, id: 32 hex chars
 *   cancel_request(id: String)
 *   show_banner() / hide_banner()                  # sticky banner at the bottom of the screen
 *   mode()                                        # official_test | live
 */
public final class SudokuAds extends GodotPlugin {
    private static final String REWARDED_UNIT = BuildConfig.REWARDED_UNIT;
    private static final String INTERSTITIAL_UNIT = BuildConfig.INTERSTITIAL_UNIT;
    private static final String BANNER_UNIT = BuildConfig.BANNER_UNIT;
    private static final int LOAD_TIMEOUT_MS = 30000;

    private final SignalInfo result = new SignalInfo("ad_result", String.class, String.class);
    private final Handler main = new Handler(Looper.getMainLooper());
    private final AdGate gate = new AdGate();

    private RewardedAdLoader rewardedLoader;
    private RewardedAd rewardedAd;
    private InterstitialAdLoader interstitialLoader;
    private InterstitialAd interstitialAd;
    private BannerAdView banner;

    private boolean ready, initializing, dead;
    private int initGeneration;

    public SudokuAds(Godot godot) { super(godot); }

    @Override public String getPluginName() { return "SudokuAds"; }
    @Override public Set<SignalInfo> getPluginSignals() { return Collections.singleton(result); }

    @UsedByGodot public String mode() { return BuildConfig.AD_MODE; }

    @UsedByGodot public void request_ad(final String kind, final String id) { main.post(() -> start(kind, id)); }
    @UsedByGodot public void cancel_request(final String id) { main.post(() -> cancel(id)); }
    @UsedByGodot public void show_banner() { main.post(this::showBanner); }
    @UsedByGodot public void hide_banner() { main.post(this::hideBanner); }

    private void tell(String id, AdGate.Out out) {
        if (out == AdGate.Out.NONE || dead) return;
        String value = out == AdGate.Out.EARN ? "complete" : (out == AdGate.Out.CANCEL ? "cancel" : "error");
        // GodotPlugin.emitSignal itself routes to the engine thread.
        emitSignal(result, id, value);
    }

    private boolean activityReady() {
        Activity a = getActivity();
        return !dead && a != null && !a.isDestroyed() && !a.isFinishing();
    }

    private void start(String kind, String id) {
        if (!("rewarded".equals(kind) || "interstitial".equals(kind)) || !activityReady() || !gate.start(kind, id)) {
            tell(id, AdGate.Out.FAIL);
            return;
        }
        main.postDelayed(() -> { if (gate.same(id) && !gate.presenting()) fail(id); }, LOAD_TIMEOUT_MS);
        if (ready) { load(id); return; }
        ensureSdk();
    }

    private void ensureSdk() {
        if (ready || initializing || !activityReady()) return;
        final Activity a = getActivity();
        initializing = true;
        final int sequence = ++initGeneration;
        main.postDelayed(() -> {
            if (initializing && sequence == initGeneration) {
                ++initGeneration;
                initializing = false;
                String id = gate.id();
                if (id != null) fail(id);
            }
        }, LOAD_TIMEOUT_MS + 1000);
        try {
            // Conservative defaults: no location tracking, no ad analytics reporting.
            // Call setUserConsent(true) after an in-game consent dialog if you collect consent.
            YandexAds.setUserConsent(false);
            YandexAds.setLocationTracking(false);
            YandexAds.setAgeRestricted(true);
            YandexAds.setAppAdAnalyticsReporting(false);
            YandexAds.initialize(a.getApplicationContext(), () -> main.post(() -> {
                if (dead || sequence != initGeneration) return;
                initializing = false;
                ready = true;
                String pending = gate.id();
                if (pending != null) load(pending);
            }));
        } catch (RuntimeException e) {
            initializing = false;
            String id = gate.id();
            if (id != null) fail(id);
        }
    }

    private void load(final String id) {
        if (!activityReady() || !gate.same(id)) { if (gate.same(id)) fail(id); return; }
        try {
            if ("interstitial".equals(gate.kind())) loadInterstitial(id);
            else loadRewarded(id);
        } catch (RuntimeException e) { fail(id); }
    }

    private void loadRewarded(final String id) {
        if (rewardedLoader == null) rewardedLoader = new RewardedAdLoader(getActivity());
        rewardedLoader.loadAd(new AdRequest.Builder(REWARDED_UNIT).build(), new RewardedAdLoadListener() {
            @Override public void onAdFailedToLoad(AdRequestError error) { if (gate.same(id)) fail(id); }
            @Override public void onAdLoaded(RewardedAd value) {
                if (!gate.same(id)) return;
                if (!activityReady() || !getActivity().hasWindowFocus()) { fail(id); return; }
                rewardedAd = value;
                value.setAdEventListener(new RewardedAdEventListener() {
                    @Override public void onAdShown() {}
                    @Override public void onAdClicked() {}
                    @Override public void onAdImpression(ImpressionData data) {}
                    @Override public void onAdFailedToShow(AdError error) { if (gate.same(id)) fail(id); }
                    @Override public void onRewarded(Reward reward) {
                        // ONLY this native SDK callback can ever signal a reward.
                        tell(id, gate.earned(id));
                    }
                    @Override public void onAdDismissed() {
                        if (!gate.same(id)) return;
                        gate.markClosed(id);
                        // Let any SDK reward already queued on the main thread arrive first.
                        main.postDelayed(() -> {
                            if (gate.same(id)) { AdGate.Out out = gate.close(id); releaseAd(); tell(id, out); }
                        }, 250);
                    }
                });
                if (!gate.show(id)) { releaseAd(); return; }
                try { value.show(getActivity()); } catch (RuntimeException e) { fail(id); }
            }
        });
    }

    private void loadInterstitial(final String id) {
        if (interstitialLoader == null) interstitialLoader = new InterstitialAdLoader(getActivity());
        interstitialLoader.loadAd(new AdRequest.Builder(INTERSTITIAL_UNIT).build(), new InterstitialAdLoadListener() {
            @Override public void onAdFailedToLoad(AdRequestError error) { if (gate.same(id)) fail(id); }
            @Override public void onAdLoaded(InterstitialAd value) {
                if (!gate.same(id)) return;
                if (!activityReady() || !getActivity().hasWindowFocus()) { fail(id); return; }
                interstitialAd = value;
                value.setAdEventListener(new InterstitialAdEventListener() {
                    @Override public void onAdShown() {}
                    @Override public void onAdClicked() {}
                    @Override public void onAdImpression(ImpressionData data) {}
                    @Override public void onAdFailedToShow(AdError error) { if (gate.same(id)) fail(id); }
                    @Override public void onAdDismissed() {
                        if (!gate.same(id)) return;
                        AdGate.Out out = gate.close(id);
                        releaseAd();
                        tell(id, out);
                    }
                });
                if (!gate.show(id)) { releaseAd(); return; }
                try { value.show(getActivity()); } catch (RuntimeException e) { fail(id); }
            }
        });
    }

    private void releaseAd() {
        if (rewardedAd != null) { rewardedAd.setAdEventListener(null); rewardedAd = null; }
        if (interstitialAd != null) { interstitialAd.setAdEventListener(null); interstitialAd = null; }
    }

    private void fail(String id) {
        AdGate.Out out = gate.error(id);
        if (rewardedLoader != null) rewardedLoader.cancelLoading();
        if (interstitialLoader != null) interstitialLoader.cancelLoading();
        releaseAd();
        tell(id, out);
    }

    private void cancel(String id) {
        if (!gate.same(id)) return;
        boolean shown = gate.presenting();
        gate.cancel(id);
        if (!shown) {
            if (rewardedLoader != null) rewardedLoader.cancelLoading();
            if (interstitialLoader != null) interstitialLoader.cancelLoading();
        }
        if (!gate.same(id)) releaseAd();
    }

    private void showBanner() {
        if (dead) return;
        Activity a = getActivity();
        if (a == null || a.isDestroyed() || a.isFinishing()) return;
        if (banner != null) { banner.setVisibility(View.VISIBLE); return; }
        try {
            BannerAdView view = new BannerAdView(a);
            int widthDp = Math.round(a.getResources().getDisplayMetrics().widthPixels / a.getResources().getDisplayMetrics().density);
            view.setAdSize(BannerAdSize.sticky(a, widthDp));
            view.setBannerAdEventListener(new BannerAdEventListener() {
                @Override public void onAdLoaded() {}
                @Override public void onAdFailedToLoad(AdRequestError error) {}
                @Override public void onAdClicked() {}
                @Override public void onImpression(ImpressionData data) {}
            });
            FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
            a.addContentView(view, params);
            view.loadAd(new AdRequest.Builder(BANNER_UNIT).build());
            banner = view;
        } catch (RuntimeException e) { banner = null; }
    }

    private void hideBanner() {
        if (banner != null) banner.setVisibility(View.GONE);
    }

    private void destroyBanner() {
        if (banner == null) return;
        banner.destroy();
        banner = null;
    }

    @Override public void onMainStop() {
        String id = gate.id();
        // A fullscreen SDK Activity stops Godot itself. Do not mistake its launch for an abort.
        if (id != null && !gate.presenting()) fail(id);
    }

    @Override public void onMainDestroy() {
        dead = true;
        main.removeCallbacksAndMessages(null);
        gate.clear();
        if (rewardedLoader != null) rewardedLoader.cancelLoading();
        if (interstitialLoader != null) interstitialLoader.cancelLoading();
        rewardedLoader = null;
        interstitialLoader = null;
        releaseAd();
        destroyBanner();
    }
}
