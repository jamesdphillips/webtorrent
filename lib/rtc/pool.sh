rtc_pool_open() {
    rtc_jobs=;rtc_count=0;rtc_root=$work/rtc
    mkdir "$rtc_root" || return 1
    rtc_hash=$(od -An -v -tx1 "$work/info-sha" | tr -d ' \n')
    rtc_peer=$(od -An -v -tx1 "$work/peer-id" | tr -d ' \n')
    rtc_deadline=$(($(transport_now "$work/udp-pipe")+120000))
    while IFS= read -r rtc_url;do
        case $rtc_url in ws://*|wss://*) ;; *) continue;;esac
        rtc_count=$((rtc_count+1));[ "$rtc_count" -le 4 ] || break
        mkdir "$rtc_root/$rtc_count"
        LIB_DIR=$LIB_DIR WS_PARENT=$rtc_root/$rtc_count /bin/sh "$LIB_DIR/ws/peer-session.sh" \
            "$rtc_root/$rtc_count" "$rtc_hash" "$rtc_peer" "$total" "$$" "$rtc_url" \
            >"$rtc_root/$rtc_count/session.log" 2>&1 & rtc_pid=$!
        rtc_jobs="$rtc_jobs $rtc_pid"
    done <"$work/trackers"
}
rtc_pool_close() {
    for rtc_session in "$rtc_root"/*;do
        [ ! -d "$rtc_session" ] || : >"$rtc_session/stop"
    done
    for rtc_pid in ${rtc_jobs-};do wait "$rtc_pid" || :;done
    rtc_jobs=
}
peer_pool_discover() {
    for rtc_path in "$rtc_root"/*/peers/*;do
        [ "$pool_count" -lt 4 ] || break
        [ -f "$rtc_path/transport.ready" ] && [ ! -f "$rtc_path/attached" ] || continue
        read -r rtc_stream <"$rtc_path/stream.owner" || continue
        kill -0 "$rtc_stream" 2>/dev/null || continue
        read -r rtc_expected <"$rtc_path/peer-id" || continue
        pool_serial=$((pool_serial+1));pool_dir=$work/downloads/$pool_serial
        mkdir "$pool_dir";printf '%s\n' "$pool_now" >"$pool_dir/since"
        printf '%s\n' "$rtc_path" >"$pool_dir/rtc"
        : >"$rtc_path/attached"
        LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/peer/fetch.sh";peer_fetch_exec "$@"' rtc-fetch \
            "$work" "$pool_serial" rtc 0 "$rtc_expected" "$resume" "$state" stream "$rtc_stream" \
            <"$rtc_path/receive" >"$rtc_path/send" 5<&- & pool_pid=$!
        pool_jobs="$pool_jobs $pool_serial:$pool_pid";peer_jobs="$peer_jobs $pool_pid"
        printf '%s\n' "$pool_pid" >"$pool_dir/pid";: >"$pool_dir/launched"
        pool_count=$((pool_count+1))
    done
}
peer_pool_pending() {
    [ "$pool_now" -lt "$rtc_deadline" ] || return 1
    for rtc_pid in $rtc_jobs;do kill -0 "$rtc_pid" 2>/dev/null && return 0;done
    return 1
}
peer_pool_release() {
    [ ! -s "$1/rtc" ] || {
        IFS= read -r rtc_path <"$1/rtc"
        [ ! -d "$rtc_path" ] || : >"$rtc_path/release"
    }
}
