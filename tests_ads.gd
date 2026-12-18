extends SceneTree
## Headless tests for the AdManager <-> native SDK bridge.
## A fake singleton stands in for the Android plugin, so this runs on desktop.

class FakeNative:
	extends RefCounted
	signal ad_result(id: String, outcome: String)
	var mode_value := "official_test"
	var kinds: Array = []
	var ids: Array = []
	var banners: Array = []

	func mode() -> String:
		return mode_value

	func request_ad(kind: String, id: String) -> void:
		kinds.append(kind)
		ids.append(id)

	func cancel_request(_id: String) -> void:
		pass

	func show_banner() -> void:
		banners.append(true)

	func hide_banner() -> void:
		banners.append(false)

	func finish(outcome: String) -> void:
		ad_result.emit(ids.back(), outcome)

func _initialize():
	run.call_deferred()

func run():
	var ads = preload("res://ad_manager.gd").new()
	root.add_child(ads)
	assert(not ads.has_sdk())

	var fake := FakeNative.new()
	ads.native = fake
	fake.ad_result.connect(ads._on_native_result)
	assert(ads.has_sdk() and ads.is_test_ads())

	# A request reaches the native side with a 32-hex correlation id.
	var got := []
	assert(ads.request("rewarded", func(outcome): got.append(outcome)))
	assert(fake.kinds == ["rewarded"] and fake.ids[0].length() == 32)
	assert(fake.ids[0].is_valid_hex_number())

	# Only one request at a time.
	assert(not ads.request("interstitial", func(_outcome): pass))

	# A stale result for another id is ignored.
	fake.ad_result.emit("f".repeat(32), "complete")
	assert(got.is_empty())

	# The matching result resolves the callback exactly once.
	fake.finish("complete")
	assert(got == ["complete"])
	fake.finish("cancel")
	assert(got == ["complete"])

	# A cancelled rewarded view never reports a reward.
	assert(ads.request("rewarded", func(outcome): got.append(outcome)))
	fake.finish("cancel")
	assert(got == ["complete", "cancel"])

	# Unknown outcome strings degrade to "error".
	assert(ads.request("interstitial", func(outcome): got.append(outcome)))
	fake.finish("weird")
	assert(got.back() == "error")

	# The banner is toggled once per state change.
	ads.banner(true)
	ads.banner(true)
	ads.banner(false)
	assert(fake.banners == [true, false])

	# Gameplay reward kinds map to the rewarded block the native plugin expects.
	assert(ads.request("second_chance", func(outcome): got.append(outcome)))
	assert(fake.kinds.back() == "rewarded")
	fake.finish("complete")
	assert(got.back() == "complete")
	assert(ads.request("hint", func(outcome): got.append(outcome)))
	assert(fake.kinds.back() == "rewarded")
	fake.finish("cancel")
	assert(got.back() == "cancel")

	# Unknown kinds never reach native code and do not block later requests.
	var sent := fake.kinds.size()
	assert(not ads.request("bogus", func(_outcome): pass))
	assert(fake.kinds.size() == sent)
	assert(ads.request("rewarded", func(outcome): got.append(outcome)))
	assert(fake.kinds.back() == "rewarded")
	fake.finish("complete")
	assert(got.back() == "complete")

	print("ADS PASS")
	quit()
