rtc_sessions_open() {
    rtc_jobs=;rtc_count=0;rtc_root=$1
    mkdir "$rtc_root" || return 1
    rtc_hash=$(od -An -v -tx1 "$work/info-sha" | tr -d ' \n')
    rtc_peer=$(od -An -v -tx1 "$work/peer-id" | tr -d ' \n')
    rtc_deadline=$(($(transport_now "$work/udp-pipe")+120000))
    while IFS= read -r rtc_url;do
        case $rtc_url in ws://*|wss://*) ;; *) continue;;esac
        rtc_count=$((rtc_count+1));[ "$rtc_count" -le 4 ] || break
        mkdir "$rtc_root/$rtc_count"
        LIB_DIR=$LIB_DIR WS_PARENT=$rtc_root/$rtc_count /bin/sh "$LIB_DIR/ws/peer-session.sh" \
            "$rtc_root/$rtc_count" "$rtc_hash" "$rtc_peer" "$2" "$$" "$rtc_url" \
            >"$rtc_root/$rtc_count/session.log" 2>&1 & rtc_pid=$!
        rtc_jobs="$rtc_jobs $rtc_pid"
    done <"$work/trackers"
}
rtc_sessions_close() {
    for rtc_session in "$rtc_root"/*;do
        [ ! -d "$rtc_session" ] || : >"$rtc_session/stop"
    done
    for rtc_pid in ${rtc_jobs-};do wait "$rtc_pid" || :;done
    rtc_jobs=
}
