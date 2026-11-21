# Request normal-loop shutdown before the owner's generic signal cleanup.
ICE_ROOT=${ICE_ROOT-$LIB_DIR/rtc}
. "$ICE_ROOT/browser-owned.sh"
browser_turn_stop() {
    for gather in "$root"/restart[0-9]*/gather;do
        [ -s "$gather/manager-pid" ] || continue
        : >"$gather/stop"
    done
    for turn_base in "$root"/base[0-9]*;do
        [ -s "$turn_base/worker-pid" ] || continue
        : >"$turn_base/stop"
    done
    for turn_base in "$root"/base[0-9]*;do
        [ -s "$turn_base/worker-pid" ] || continue
        read -r turn_job <"$turn_base/worker-pid" || continue
        browser_owned_wait "$turn_job"
    done
    for gather in "$root"/restart[0-9]*/gather;do
        [ -s "$gather/manager-pid" ] || continue
        read -r turn_job <"$gather/manager-pid" || continue
        browser_owned_wait "$turn_job"
    done
}
