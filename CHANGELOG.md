# Changelog

## v0.1.0 — 2026-05-25

Initial release.

- KSU / SukiSU / Magisk module skeleton
- Auto-dump of /odm/etc/camera and /vendor/etc/camera at install time
- HAL property reset on every boot (persist.vendor.camera.*, persist.sys.oplus.camera.*)
- XML whitelist patcher (in-place append of package names to every
  &lt;whitelist&gt;/&lt;packages&gt;/&lt;pkg_list&gt;/&lt;client_list&gt;/&lt;allowlist&gt; element it finds)
- Default whitelist includes TaroGram + Cherrygram + popular camera apps
- Logging to /sdcard/SennaCamUnlock/ and /data/adb/modules/senna_cam_unlock/
