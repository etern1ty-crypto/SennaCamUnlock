# SennaCamUnlock

> KernelSU / SukiSU / Magisk module that whitelists third-party apps in the
> OPLUS / Qualcomm camera HAL on **Realme GT Neo 5 (RMX3706)** and other
> _senna / taro_ family devices.

Stock Realme UI 7.0 silently downgrades non-whitelisted camera clients to
the main wide sensor — so TikTok, Instagram, Telegram, Snap and most camera
apps can never reach the **ultrawide**, **telephoto** or **2× front
zoom** even though the hardware is fully capable.

This module:

1. Sets `persist.vendor.camera.*` / `persist.sys.oplus.camera.*` properties
   that disable the HAL package guard.
2. Overlays `/odm/etc/camera/*.xml` and `/vendor/etc/camera/*.xml` with a
   patched copy that adds your chosen package names to every whitelist /
   pkg_list / client_list element it finds.
3. Re-applies the props on every boot via `service.sh`.

It is designed to pair with [TaroGram](https://github.com/etern1ty-crypto/TaroGram)
(an optimised Telegram fork for this device), but works with **any** app —
just add the package name to `packages.txt`.

## Supported devices

- **Realme GT Neo 5** (RMX3706, RMX3708) — _senna / taro_
- Realme GT3 — same hardware, region-rebrand
- Any device on the Snapdragon 8+ Gen 1 _senna_ board with Realme UI 7.0+

The module installs on any rooted device but only the property layer is
truly device-agnostic. The XML overlay payload is built from the dump of
**your own** ROM at install time, so the schema always matches what your
HAL actually parses.

## Requirements

- Bootloader unlocked
- KernelSU 0.6+ / SukiSU Ultra / Magisk 20.4+
- Realme UI 7.0 (Android 14) or AOSP-based ROM with the OPLUS camera HAL

## Install

1. Download the latest `SennaCamUnlock-vX.Y.Z.zip` from
   [Releases](https://github.com/etern1ty-crypto/SennaCamUnlock/releases).
2. Open KSU / SukiSU / Magisk Manager → Modules → Install from storage.
3. Reboot.
4. On first install the module dumps your live camera HAL XML files to
   `/sdcard/SennaCamUnlock/dump/` and writes a default
   `/sdcard/SennaCamUnlock/packages.txt`. To add more packages, edit that
   file then reinstall the module (KSU / Magisk re-runs `customize.sh`).

## Default whitelist

The module ships with a default `packages.txt` that includes:

| Package | App |
|---|---|
| `app.tarogram.android` | TaroGram (this project's Telegram fork) |
| `uz.unnarsx.cherrygram` | Cherrygram (upstream base) |
| `com.zhiliaoapp.musically` | TikTok (Global) |
| `com.ss.android.ugc.aweme` | TikTok / Douyin (国内) |
| `com.snapchat.android` | Snapchat |
| `com.instagram.android` | Instagram |

Edit `/sdcard/SennaCamUnlock/packages.txt` to add your own.

## Logs

Install log: `/sdcard/SennaCamUnlock/install.log`
Per-boot log: `/data/adb/modules/senna_cam_unlock/run.log`
Post-fs-data log: `/data/adb/modules/senna_cam_unlock/post-fs-data.log`

## How it works

```
+----------------------+
| customize.sh (once)  |
|  - dump HAL XMLs     |
|  - patch packages    |
|  - stage overlay     |
+----------+-----------+
           |
           v
+---------------------------+
| post-fs-data.sh (every    |     persist.vendor.camera.privapp.list.disable=1
| boot, before zygote)      | --> persist.vendor.camera.allow.thirdparty=1
+-----------+---------------+     persist.sys.oplus.camera.whitelist.enable=0
            |
            v
+---------------------------+
| KSU/Magisk mount engine   |     bind-mount $MODPATH/system/... over
| (every boot, late)        | --> /odm/etc/camera/* and /vendor/etc/camera/*
+-----------+---------------+
            |
            v
+---------------------------+
| service.sh (every boot)   |     re-apply props, chmod overlay, log
+---------------------------+
```

## Caveats

- This **does not** spoof your app's package as `com.google.GoogleCamera`
  or similar. It targets the legitimate HAL whitelist path.
- If your ROM's camera XML schema is very different from what the patcher
  recognises, no overlay will be staged — only the property layer applies.
  Open an issue with the contents of `/sdcard/SennaCamUnlock/dump/`.
- Module is read-only. To uninstall: remove it from KSU/Magisk Manager and
  reboot.

## License

GPL-2.0 — same as upstream Magisk module template.
