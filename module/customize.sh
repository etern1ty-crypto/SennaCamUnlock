#!/system/bin/sh
##############################################################################
# SennaCamUnlock — install-time configuration
#
# Detects the Realme GT Neo 5 (senna / taro family — RMX3706, RMX3708 and
# 22623/22624/22625 sub-variants) and stages an overlay tree that the
# Magisk / KSU mount engine will bind-mount on top of /odm/etc/camera and
# /vendor/etc/camera so the camera HAL accepts our whitelisted packages.
#
# The actual XML overlay payloads are *not* shipped with this module —
# they need to be generated from the user's own ROM (different builds of
# Realme UI 7.0 ship slightly different XML schemas, so the safe path is:
#
#   1) Install this module — it will dump the current camera HAL XML
#      files into /sdcard/SennaCamUnlock/dump/ on first install.
#   2) Run the bundled `pkg-add.sh` helper to patch the dumps with your
#      target packages (default: app.tarogram.android + popular apps).
#   3) Reinstall the module — it picks up the patched dumps and uses
#      them as the overlay payload.
#
# This 2-step flow is intentional: hard-coding the XML schema risks
# bricking the camera HAL if it doesn't match the installed ROM.
##############################################################################

# Magisk / KSU set these for us:
#   MAGISK_VER_CODE, KSU, KSU_VER_CODE, BOOTMODE, MODPATH, TMPDIR

SKIPUNZIP=0
LOG="/sdcard/SennaCamUnlock/install.log"
DUMP="/sdcard/SennaCamUnlock/dump"
PKGCONF="/sdcard/SennaCamUnlock/packages.txt"
DEFAULT_PACKAGES="
app.tarogram.android
uz.unnarsx.cherrygram
com.zhiliaoapp.musically
com.ss.android.ugc.aweme
com.snapchat.android
com.instagram.android
"

mkdir -p "$(dirname "$LOG")" "$DUMP"
exec >> "$LOG" 2>&1

log() {
    ui_print "$1"
    echo "[$(date '+%F %T')] $1"
}

abort_msg() {
    log "! $1"
    abort "$1"
}

############################################
# 1. Sanity: device detection (senna / taro)
############################################
DEVICE=$(getprop ro.product.device)
MODEL=$(getprop ro.product.model)
BOARD=$(getprop ro.product.board)
MANUFACTURER=$(getprop ro.product.manufacturer)
ANDROID_VER=$(getprop ro.build.version.release)
QC_PLATFORM=$(getprop ro.board.platform)

log "----------------------------------------"
log "SennaCamUnlock v0.1.0 install"
log "Device:       $DEVICE"
log "Model:        $MODEL"
log "Board:        $BOARD"
log "Manufacturer: $MANUFACTURER"
log "Android:      $ANDROID_VER"
log "QC platform:  $QC_PLATFORM"
log "----------------------------------------"

case "$DEVICE" in
    senna|taro|RMX3706*|RMX3708*)
        log "- Recognized senna/taro target"
        ;;
    *)
        log "- Unknown device. Module will still install but no overlay will"
        log "  be staged. Pull /vendor/etc/camera + /odm/etc/camera XMLs"
        log "  manually and patch packages.txt before reinstalling."
        ;;
esac

############################################
# 2. Dump current camera HAL configuration
############################################
log "- Dumping current camera HAL XMLs to $DUMP"
rm -rf "$DUMP"
mkdir -p "$DUMP/odm" "$DUMP/vendor"

for d in /odm/etc/camera /vendor/etc/camera; do
    [ -d "$d" ] || continue
    target_root="$DUMP/$(basename "$(dirname "$d")")"
    log "  copying $d -> $target_root"
    cp -a "$d/." "$target_root/" 2>/dev/null || true
done

# Also try the OPLUS cammidasservice config dir (Realme UI 7.0)
for d in /odm/etc/cammidas /odm/etc/oplus_camera; do
    [ -d "$d" ] || continue
    target="$DUMP/oplus_$(basename "$d")"
    cp -a "$d" "$target" 2>/dev/null || true
done

# Camera-related getprop snapshot
getprop | grep -iE 'camera|cammidas' > "$DUMP/getprop_camera.txt" 2>/dev/null || true

############################################
# 3. Build whitelist
############################################
if [ ! -f "$PKGCONF" ]; then
    log "- packages.txt missing — writing defaults to $PKGCONF"
    printf "%s\n" $DEFAULT_PACKAGES > "$PKGCONF"
fi
PKGS=$(grep -v '^#' "$PKGCONF" | grep -v '^[[:space:]]*$' | sort -u)
log "- Packages to whitelist:"
for p in $PKGS; do log "    $p"; done

############################################
# 4. Patch HAL XMLs in $DUMP (if any)
#
# This is conservative: we walk every *.xml in the dump and, for any
# file containing a <whitelist>, <package>, <pkg> or <client> root
# element, we *append* missing packages to it. Files we don't
# recognise are skipped (and not staged into the overlay).
############################################
PATCHED_COUNT=0
STAGED=0

stage_file() {
    src="$1"
    rel="$2"   # path relative to /
    dst="$MODPATH/system$rel"
    mkdir -p "$(dirname "$dst")"
    cp -f "$src" "$dst"
    STAGED=$((STAGED + 1))
    log "    staged $rel"
}

for f in $(find "$DUMP" -type f -name '*.xml' 2>/dev/null); do
    rel=$(echo "$f" | sed -E "s#^$DUMP/odm/#/odm/etc/camera/#; s#^$DUMP/vendor/#/vendor/etc/camera/#")
    [ "$rel" = "$f" ] && continue   # skip files we don't know the canonical path for

    # Does this look like a whitelist?
    if grep -qE '<(whitelist|packages?|pkg_list|client_list|allowlist)\b' "$f"; then
        cp "$f" "$f.patched"
        for pkg in $PKGS; do
            if ! grep -q "$pkg" "$f.patched"; then
                # Insert before the closing root tag. Try most-likely tags.
                for tag in whitelist packages pkg_list client_list allowlist; do
                    if grep -q "</$tag>" "$f.patched"; then
                        sed -i "s#</$tag>#    <package name=\"$pkg\"/>\n</$tag>#" "$f.patched"
                        break
                    fi
                done
            fi
        done
        stage_file "$f.patched" "$rel"
        PATCHED_COUNT=$((PATCHED_COUNT + 1))
    fi
done

log "- Patched $PATCHED_COUNT XML file(s), staged $STAGED overlay file(s)"

if [ "$STAGED" -eq 0 ]; then
    log "! No whitelist XMLs were detected in $DUMP."
    log "  This usually means your ROM uses a different config layout."
    log "  The module will still install, the runtime resetprop layer"
    log "  may be enough on its own. Check the dump in $DUMP and open"
    log "  an issue at https://github.com/etern1ty-crypto/SennaCamUnlock"
fi

############################################
# 5. Ship the helper scripts
############################################
cp -f "$MODPATH/service.sh" "$MODPATH/service.sh" 2>/dev/null || true
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/service.sh"       0 0 0755
set_perm "$MODPATH/post-fs-data.sh"  0 0 0755 2>/dev/null || true

log "- Install finished. Reboot to activate."
log "- Per-boot logs will appear under /data/adb/modules/$MODID/run.log"
