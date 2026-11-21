rtc_seed_worker_launch() {
    LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$@"' rtc-seed \
        "$rtc_seed_data" stream "$rtc_seed_peer" <"$rtc_seed_contact/receive" >"$rtc_seed_contact/send" &rtc_seed_worker=$!
}
rtc_seed_collect() {
    rtc_seed_alive=;rtc_seed_count=0
    for rtc_seed_worker in $rtc_seed_workers;do
        read -r rtc_seed_contact <"$rtc_seed_data/workers/$rtc_seed_worker"
        rtc_seed_live=no
        if [ -f "$rtc_seed_contact/transport.ready" ] && read -r rtc_seed_stream <"$rtc_seed_contact/stream.owner";then
            kill -0 "$rtc_seed_stream" 2>/dev/null && rtc_seed_live=yes
        fi
        if [ -s "$rtc_seed_data/peers/$rtc_seed_worker/activity" ];then
            read -r rtc_seed_activity <"$rtc_seed_data/peers/$rtc_seed_worker/activity"
            [ "$((rtc_seed_now-rtc_seed_activity))" -lt 120000 ] || rtc_seed_live=no
        fi
        [ "$rtc_seed_live" = yes ] || stop_children "$rtc_seed_worker"
        if kill -0 "$rtc_seed_worker" 2>/dev/null;then
            rtc_seed_alive="$rtc_seed_alive $rtc_seed_worker";rtc_seed_count=$((rtc_seed_count+1));continue
        fi
        wait "$rtc_seed_worker" 2>/dev/null || :
        if [ -s "$rtc_seed_data/peers/$rtc_seed_worker/uploaded" ];then
            read -r rtc_seed_value <"$rtc_seed_data/peers/$rtc_seed_worker/uploaded"
            rtc_seed_retired=$((rtc_seed_retired+rtc_seed_value))
        fi
        [ ! -d "$rtc_seed_contact" ] || : >"$rtc_seed_contact/release"
        rm -rf "$rtc_seed_data/peers/$rtc_seed_worker"
        rm "$rtc_seed_data/workers/$rtc_seed_worker"
        [ ! -d "$rtc_seed_contact" ] || : >"$rtc_seed_contact/seed-detached"
    done
    rtc_seed_workers=$rtc_seed_alive
}
rtc_seed_attach() {
    for rtc_seed_contact in "$rtc_seed_trackers"/*/peers/*;do
        [ "$rtc_seed_count" -lt 4 ] || break
        [ -f "$rtc_seed_contact/transport.ready" ] && [ ! -f "$rtc_seed_contact/seed-attached" ] || continue
        mkdir "$rtc_seed_contact/app-lock" 2>/dev/null || continue
        if [ ! -f "$rtc_seed_contact/transport.ready" ];then rmdir "$rtc_seed_contact/app-lock";continue;fi
        if ! read -r rtc_seed_stream <"$rtc_seed_contact/stream.owner";then rmdir "$rtc_seed_contact/app-lock";continue;fi
        kill -0 "$rtc_seed_stream" 2>/dev/null || { rmdir "$rtc_seed_contact/app-lock";continue; }
        read -r rtc_seed_peer <"$rtc_seed_contact/peer-id" || { rmdir "$rtc_seed_contact/app-lock";continue; }
        case $rtc_seed_peer in *[!0-9a-f]*) rmdir "$rtc_seed_contact/app-lock";return 1;;esac
        [ "${#rtc_seed_peer}" -eq 40 ] || { rmdir "$rtc_seed_contact/app-lock";return 1; }
        rtc_seed_worker_launch
        rtc_seed_workers="$rtc_seed_workers $rtc_seed_worker"
        printf '%s\n' "$rtc_seed_contact" >"$rtc_seed_data/workers/$rtc_seed_worker"
        : >"$rtc_seed_contact/seed-attached"
        rmdir "$rtc_seed_contact/app-lock"
        rtc_seed_count=$((rtc_seed_count+1))
    done
}
