class_name Updates
## In-app updates from the project's GitHub Releases. CI publishes every build
## to one of two rolling releases: "stable" (the main branch) and "test" (work
## in progress). Each holds version.json, the game pack and the APK.
##
## Most updates are a game pack: downloaded, then mounted at the next start by
## the Boot autoload, with no reinstall. When the APK side changes (the native
## plugin, the autoloads, boot.gd), build.json's "base" goes up and the update
## installs the new APK instead.

const REPO := "droolingpacman/Knighty-Tasks"
const CHANNELS := ["stable", "test"]
const CHANNEL_NAMES := {"stable": "Stable", "test": "Test"}
const MANIFEST := "version.json"
const PACK_FILE := "KnightlyTasks.pck"
const APK_FILE := "KnightlyTasks.apk"
const APK_PATH := "user://update/KnightlyTasks.apk"


static func url(channel: String, file: String) -> String:
	return "https://github.com/%s/releases/download/%s/%s" % [REPO, channel, file]


## What to do with a published build. Returns {"action": "none" | "pack" | "apk", "text": "..."},
## plus "retry": true when it's the build that was rolled back (bad_build): still offered, since a
## start can fail for reasons that aren't the build's fault, but never announced on its own.
## running: build.json of what runs now; apk: build.json shipped in the APK.
static func plan(manifest: Dictionary, running: Dictionary, apk: Dictionary, channel: String, bad_build := -1) -> Dictionary:
	if not manifest.has("build") or not manifest.has("base"):
		return {"action": "none", "text": "No %s build has been published yet." % CHANNEL_NAMES.get(channel, channel)}
	var b := int(manifest["build"])
	var same_channel: bool = running.get("channel", "") == channel
	if b == int(running.get("build", 0)):
		return {"action": "none", "text": "Up to date: build %d." % b}
	if same_channel and b < int(running.get("build", 0)):
		return {"action": "none", "text": "Up to date: you have a newer build (%d)." % int(running["build"])}
	var what := "Build %d" % b
	if not same_channel:
		what += " (%s)" % CHANNEL_NAMES.get(channel, channel)
	if int(manifest["base"]) != int(apk.get("base", 0)):
		var mb := float(manifest.get("apk_size", 0)) / 1048576.0
		return {"action": "apk", "text": "%s needs a full app install (%.0f MB)." % [what, mb]}
	var pmb := float(manifest.get("pack_size", 0)) / 1048576.0
	var plan := {"action": "pack", "text": "%s is ready (%.1f MB)." % [what, pmb]}
	if b == bad_build:
		plan["retry"] = true
		plan["text"] = "Build %d didn't finish starting last time, so the game went back. Download it again to retry (%.1f MB)." % [b, pmb]
	return plan


## Whether a downloaded file is the one the manifest describes: whole, and not from a build published
## between the check and the download. `kind`: "pack" or "apk". Older manifests have no checksum, only a size.
static func is_intact(path: String, manifest: Dictionary, kind: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var size := f.get_length()
	f.close()
	if manifest.has(kind + "_size") and size != int(manifest[kind + "_size"]):
		return false
	return not manifest.has(kind + "_sha256") or FileAccess.get_sha256(path) == manifest[kind + "_sha256"]


## "Build 57 · Test · a1b2c3d", or "Local build" for one made in the editor.
static func describe(info: Dictionary) -> String:
	var b := int(info.get("build", 0))
	if b == 0:
		return "Local build"
	var parts := ["Build %d" % b, CHANNEL_NAMES.get(info.get("channel", ""), str(info.get("channel", "")))]
	var commit := str(info.get("commit", ""))
	if commit != "":
		parts.append(commit.substr(0, 7))
	return " · ".join(parts)


## The pack's info file for Boot: its build.json fields plus the APK build it was fetched under.
static func pack_info(manifest: Dictionary, apk: Dictionary) -> Dictionary:
	var info := manifest.duplicate()
	info["apk_build"] = int(apk.get("build", 0))
	return info
