#!/system/bin/sh
##############################################################################
# SennaCamUnlock — post-fs-data hook
#
# Runs before zygote starts. Any property that has to be present at HAL load
# time goes here (resetprop's "non-persistent" mode keeps the value across
# the boot but doesn't survive a reboot — that's fine, service.sh re-applies).
##############################################################################

MODDIR=${0%/*}
LOG="$MODDIR/post-fs-data.log"

{
    echo "==== $(date '+%F %T') post-fs-data ===="

    # These two are read by the QC Camera HAL when libcamx loads in
    # cameraserver. Setting them later (in service.sh) is too late for
    # the first cameraserver init.
    if command -v resetprop > /dev/null 2>&1; then
        resetprop -n persist.vendor.camera.privapp.list.disable 1 2>/dev/null
        resetprop -n persist.vendor.camera.allow.thirdparty     1 2>/dev/null
        resetprop -n persist.sys.oplus.camera.whitelist.enable  0 2>/dev/null
    fi

    echo "post-fs-data done"
} >> "$LOG" 2>&1
