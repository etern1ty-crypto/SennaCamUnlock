#!/system/bin/sh
##############################################################################
# SennaCamUnlock — per-boot runtime layer
#
# Even when we have an XML overlay staged in $MODPATH/system, some Realme UI
# 7.0 builds also gate the camera HAL behind a few persist properties. This
# script flips the most common ones so that newly-installed third-party apps
# can request the full camera characteristic set.
#
# Safe to no-op on unknown devices: every resetprop is wrapped so a missing
# prop won't fail the boot.
##############################################################################

MODDIR=${0%/*}
LOG="$MODDIR/run.log"

{
    echo
    echo "==== $(date '+%F %T') boot ===="

    safe_resetprop() {
        key=$1
        val=$2
        if command -v resetprop > /dev/null 2>&1; then
            resetprop -n "$key" "$val" 2>/dev/null && \
                echo "resetprop $key=$val"
        else
            setprop "$key" "$val" 2>/dev/null && \
                echo "setprop $key=$val"
        fi
    }

    DEVICE=$(getprop ro.product.device)
    MODEL=$(getprop ro.product.model)
    echo "device=$DEVICE model=$MODEL"

    # ----------------------------------------------------------
    # Camera HAL gates — flip to "allow third party"
    # ----------------------------------------------------------
    # Qualcomm Camera HAL3 — disable strict client whitelist
    safe_resetprop persist.vendor.camera.privapp.list.disable 1
    safe_resetprop persist.vendor.camera.allow.thirdparty     1
    safe_resetprop persist.vendor.camera.client.whitelist     ""

    # OPLUS cammidasservice — disable package guard
    safe_resetprop persist.sys.oplus.camera.whitelist.enable  0
    safe_resetprop persist.sys.oplus.camera.thirdparty.enable 1
    safe_resetprop persist.sys.oplus.camera.thirdparty.unlock 1

    # Qualcomm EISv3 / video stabilization global enable
    safe_resetprop persist.vendor.camera.eis3.enable          1
    safe_resetprop persist.vendor.camera.lcr.enable           1   # liveness/3a reuse

    # Disable HAL camera throttling that downgrades 3rd-party to main sensor
    safe_resetprop persist.vendor.camera.downgrade.thirdparty 0

    # ----------------------------------------------------------
    # Wait for boot completion, then sync DAC permissions on overlay
    # (defensive — KSU/Magisk already do this, but doesn't hurt)
    # ----------------------------------------------------------
    while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 1; done

    for x in /odm/etc/camera /vendor/etc/camera; do
        [ -d "$x" ] && find "$x" -type f -exec chmod 644 {} \; 2>/dev/null
    done

    echo "boot apply done"
} >> "$LOG" 2>&1
