ICE_ROOT=${ICE_ROOT-$LIB_DIR/rtc};export ICE_ROOT
seed_rtc_open() {
    rtc_seed_pid=
    while IFS= read -r rtc_seed_url;do
        case $rtc_seed_url in ws://*|wss://*)
            /bin/sh "$ICE_ROOT/seed-manager.sh" "$root" "$$" >"$root/rtc-seed.log" 2>&1 3>&- 7>&- 8<&- &rtc_seed_pid=$!
            break ;;
        esac
    done <"$root/trackers"
}
seed_rtc_close() {
    stop_children "${rtc_seed_pid-}";rtc_seed_pid=
}
