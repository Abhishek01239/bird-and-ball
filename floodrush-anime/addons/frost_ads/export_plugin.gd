@tool
extends EditorExportPlugin
const TEST_APP := "ca-app-pub-3940256099942544~3347511713" ## Google's public sample app

func _get_name() -> String:
	return "FrostAds"

func _supports_platform(p: EditorExportPlatform) -> bool:
	return p is EditorExportPlatformAndroid

func _get_android_libraries(_p: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return ["frost_ads/bin/frost_ads.aar"]

func _get_android_dependencies(_p: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return ["com.google.android.gms:play-services-ads:25.5.0", "com.google.android.ump:user-messaging-platform:4.0.0",
		# newer than what the ads SDK asks for: fix for CVE-2026-102554
		"com.google.guava:guava:33.7.2-android"]

func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load("res://release.cfg")
	return c

func _get_android_manifest_application_element_contents(_p: EditorExportPlatform, debug: bool) -> String:
	# runs at launch, before consent, only to check the id, and crashes a build that has none: scripts/ads.gd and FrostAds.java check it instead
	var s := "<provider android:name=\"com.google.android.gms.ads.MobileAdsInitProvider\" android:authorities=\"${applicationId}.mobileadsinitprovider\" tools:node=\"remove\" />\n"
	var id: String = TEST_APP if debug or "test_ads" in get_export_preset().get_custom_features() else _cfg().get_value("admob", "app_id", "")
	if id == "":
		push_warning("release.cfg has no AdMob app id: this build shows no ads")
		return s
	return s + "<meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"%s\" />\n" % id.xml_escape(true)

func _get_android_manifest_element_contents(_p: EditorExportPlatform, _debug: bool) -> String:
	# the last three: interest topics and ad tracking the game can do without
	var no := ["ACCESS_COARSE_LOCATION", "ACCESS_FINE_LOCATION", "ACCESS_BACKGROUND_LOCATION", "READ_PHONE_STATE", "READ_EXTERNAL_STORAGE", "WRITE_EXTERNAL_STORAGE",
		"ACCESS_ADSERVICES_AD_ID", "ACCESS_ADSERVICES_ATTRIBUTION", "ACCESS_ADSERVICES_TOPICS"].map(func(s: String) -> String: return "android.permission." + s)
	if _cfg().get_value("audience", "mode", "") == "children":
		no.append("com.google.android.gms.permission.AD_ID") # not allowed in games made only for children
	# an upright game asks for an upright screen by default, which hides it in the store from tablets and Chromebooks that report only a wide one
	var s := "<uses-feature android:name=\"android.hardware.screen.portrait\" android:required=\"false\" />\n"
	for q: String in no:
		s += "<uses-permission android:name=\"%s\" tools:node=\"remove\" />\n" % q
	return s
