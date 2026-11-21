. "$LIB_DIR/rtc/sessions.sh"
rtc_metadata_contact() {
    rtc_path=$1
    : >"$rtc_path/metadata-attached" || return 1
    read -r peer_stream_owner <"$rtc_path/stream.owner" || return 1
    read -r expected_id <"$rtc_path/peer-id" || return 1
    case $peer_stream_owner in ''|*[!0-9]*) return 1;;esac
    [ "$peer_stream_owner" -gt 1 ] || return 1
    case $expected_id in *[!0-9a-f]*) return 1;;esac
    [ "${#expected_id}" -eq 40 ] || return 1
    rtc_now=$(transport_now "$work/udp-pipe") || return 1
    rtc_limit=$((rtc_now+300000))
    printf '%s\n' "$rtc_now" >"$work/activity" || return 1
    cp "$work/activity" "$work/rtc-metadata-now" || return 1
    peer_transport=stream peer_clock=$work/rtc-metadata-now metadata_peer \
        <"$rtc_path/receive" >"$rtc_path/send" & rtc_metadata_job=$!
    (watch_parent "$$" "$rtc_metadata_job") & rtc_metadata_watcher=$!
    while kill -0 "$rtc_metadata_job" 2>/dev/null;do
        rtc_now=$(transport_now "$work/udp-pipe") || break
        printf '%s\n' "$rtc_now" >"$work/rtc-metadata-next" &&
            mv "$work/rtc-metadata-next" "$work/rtc-metadata-now" || break
        read -r rtc_activity <"$work/activity" || break
        [ "$rtc_now" -lt "$rtc_limit" ] && [ "$((rtc_now-rtc_activity))" -lt 30000 ] || break
        kill -0 "$peer_stream_owner" 2>/dev/null || break
        sleep .05
    done
    if kill -0 "$rtc_metadata_job" 2>/dev/null;then stop_children "$rtc_metadata_job";rtc_result=1
    else rtc_result=0;wait "$rtc_metadata_job" || rtc_result=$?;fi
    rtc_metadata_job=
    stop_children "$rtc_metadata_watcher";rtc_metadata_watcher=
    : >"$rtc_path/release" || return 1
    return "$rtc_result"
}
rtc_metadata_resolve() (
    rtc_available=no
    while IFS= read -r rtc_url;do
        case $rtc_url in ws://*|wss://*) rtc_available=yes;break;;esac
    done <"$work/trackers"
    [ "$rtc_available" = yes ] || exit 1
    . "$LIB_DIR/native/build-datagram.sh"
    . "$LIB_DIR/core/clock.sh"
    rtc_metadata_job=;rtc_metadata_watcher=;rtc_jobs=;rtc_root=
    trap 'stop_children "$rtc_metadata_job" "$rtc_metadata_watcher";[ -z "$rtc_root" ] || rtc_sessions_close' 0
    trap 'exit 143' INT HUP TERM
    [ -x "$work/udp-pipe" ] || build_datagram "$work/udp-pipe" || exit 1
    rtc_sessions_open "$work/rtc-metadata" 1 || exit 1
    while [ "$(transport_now "$work/udp-pipe")" -lt "$rtc_deadline" ];do
        for rtc_contact in "$rtc_root"/*/peers/*;do
            [ "$(transport_now "$work/udp-pipe")" -lt "$rtc_deadline" ] || exit 1
            [ -f "$rtc_contact/transport.ready" ] && [ ! -f "$rtc_contact/metadata-attached" ] || continue
            if rtc_metadata_contact "$rtc_contact";then exit 0;fi
        done
        rtc_live=no
        for rtc_pid in $rtc_jobs;do kill -0 "$rtc_pid" 2>/dev/null && rtc_live=yes;done
        [ "$rtc_live" = yes ] || break
        sleep .05
    done
    exit 1
)
