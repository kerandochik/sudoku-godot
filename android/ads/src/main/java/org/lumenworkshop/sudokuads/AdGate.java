package org.lumenworkshop.sudokuads;

/**
 * Android-free request state machine, one ad request at a time.
 * Only the SDK's own reward callback can ever produce EARN; dismissal,
 * impressions and clicks cannot.
 */
final class AdGate {
    enum Out { NONE, EARN, CANCEL, FAIL }

    private String id;
    private String kind;
    private boolean presenting, spent, canceled, dismissed;

    boolean start(String adKind, String key) {
        if (id != null || key == null || !key.matches("[0-9a-f]{32}")) return false;
        id = key;
        kind = adKind;
        presenting = spent = canceled = dismissed = false;
        return true;
    }

    boolean same(String key) { return id != null && id.equals(key); }
    boolean presenting() { return presenting; }
    String id() { return id; }
    String kind() { return kind; }

    boolean show(String key) {
        if (!same(key) || canceled || spent) return false;
        presenting = true;
        return true;
    }

    Out earned(String key) {
        if (!same(key) || !presenting || spent || canceled) return Out.NONE;
        spent = true;
        return Out.EARN;
    }

    void markClosed(String key) { if (same(key)) dismissed = true; }

    /** Interstitial dismissal counts as a completed view; rewarded needs the reward callback. */
    Out close(String key) {
        if (!same(key)) return Out.NONE;
        Out out = Out.NONE;
        if ("interstitial".equals(kind)) out = canceled ? Out.NONE : Out.EARN;
        else if (!spent && !canceled) out = Out.CANCEL;
        clear();
        return out;
    }

    Out error(String key) {
        if (!same(key)) return Out.NONE;
        boolean notify = !spent && !canceled;
        clear();
        return notify ? Out.FAIL : Out.NONE;
    }

    void cancel(String key) {
        if (!same(key)) return;
        canceled = true;
        if (!presenting || dismissed) clear();
    }

    void clear() { id = null; kind = null; presenting = spent = canceled = dismissed = false; }
}
