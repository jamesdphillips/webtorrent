. "$ICE_ROOT/channel-reset-files.sh"
channel_worker_open() {
    channel_port=${CHANNEL_PEER_PORT-5000};channel_max=65536
    [ ! -f "$root/sctp" ] || read -r channel_port channel_max <"$root/sctp" || return 1
    channel_awk=ice_check_awk_exec;channel_reset=0
    case ${CHANNEL_ASSOC_MODE-active} in active|passive) ;; *) return 1 ;; esac
    case ${CHANNEL_APP_MODE-general} in
        general) set -- -f "$LIB_DIR/sctp/rx.awk" -f "$LIB_DIR/sctp/reassemble.awk" -f "$LIB_DIR/sctp/rx-unordered.awk" \
            -f "$LIB_DIR/sctp/forward-trim.awk" -f "$LIB_DIR/sctp/forward-receive.awk" \
            -f "$LIB_DIR/sctp/send-state.awk" -f "$LIB_DIR/sctp/send-congestion.awk" -f "$LIB_DIR/sctp/send-retry.awk" \
            -f "$LIB_DIR/sctp/send-sack.awk" -f "$LIB_DIR/sctp/send-receipt.awk" -f "$LIB_DIR/sctp/send-message.awk" \
            -f "$LIB_DIR/sctp/send-abandon.awk" -f "$LIB_DIR/sctp/send-forward.awk" -f "$LIB_DIR/sctp/wfq.awk" -f "$ICE_ROOT/channel-app-schedule.awk" -f "$ICE_ROOT/channel-policy.awk" \
            -f "$ICE_ROOT/channel-app-control.awk" -f "$ICE_ROOT/channel-app-queue.awk" -f "$ICE_ROOT/channel-app-send.awk" -f "$ICE_ROOT/channel-app-inbox.awk" -f "$ICE_ROOT/channel-shutdown-ack.awk"
            channel_awk=channel_reset_awk_exec
            case ${CHANNEL_STREAM_RESET-no} in yes) channel_reset=1;;no) ;;*) return 1;;esac
            case ${CHANNEL_PARTIAL_RELIABILITY-yes} in yes) channel_pr=1;;no) channel_pr=0;;*) return 1;;esac
            case ${CHANNEL_INTERLEAVING-yes} in yes) channel_idata=1;;no) channel_idata=0;;*) return 1;;esac ;;
        *) return 1 ;;
    esac
    case ${CHANNEL_DTLS_CLIENT-yes} in yes) channel_client=1 ;; no) channel_client=0 ;; *) return 1 ;; esac
    for channel_codec in idata irx irx-message iforward irx-forward irx-reset;do set -- "$@" -f "$LIB_DIR/sctp/$channel_codec.awk";done
    mkdir "$root/messages"
    mkfifo "$root/channel.events";exec 4<>"$root/channel.events"
    "$channel_awk" -f "$LIB_DIR/sctp/packet.awk" -f "$LIB_DIR/sctp/cookie.awk" \
        -f "$LIB_DIR/sctp/message.awk" \
        -f "$LIB_DIR/sctp/sack.awk" -f "$LIB_DIR/core/utf8.awk" -f "$LIB_DIR/sctp/dcep.awk" \
        -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/sctp/tx.awk" -f "$ICE_ROOT/idata-negotiate.awk" -f "$ICE_ROOT/association-pr.awk" -f "$ICE_ROOT/association.awk" \
        -f "$ICE_ROOT/shutdown-wire.awk" -f "$ICE_ROOT/shutdown.awk" -f "$ICE_ROOT/channel-shutdown.awk" \
        -f "$ICE_ROOT/passive.awk" -f "$ICE_ROOT/passive-cookie.awk" \
        -v output="$root/channel.out" -v ready="$root/channel.ready" -v stats="$root/channel.stats" \
        -v closed="$root/channel.closed" -v shutdown_closed="$root/channel.shutdown" \
        -v local_tag="$channel_tag" -v first_tsn="$channel_first" -v association_mode="${CHANNEL_ASSOC_MODE-active}" \
        -v local_port="${CHANNEL_LOCAL_PORT-5000}" -v peer_port="$channel_port" -v peer_max="$channel_max" \
        -v cookie_request="$root/cookie.request" -v cookie_input="$root/cookie.input" \
        -v app_directory="$root/messages" -v app_status="$root/app.status" -v app_metrics="$root/app.metrics" -v dtls_client="$channel_client" -v pr_enabled="$channel_pr" -v reset_enabled="$channel_reset" -v idata_enabled="$channel_idata" "$@" \
        -f "$ICE_ROOT/channel.awk" -f "$ICE_ROOT/channel-association.awk" \
        -f "$ICE_ROOT/channel-cookie.awk" -f "$ICE_ROOT/channel-packet.awk" \
        < "$root/channel.events" 4>&- 5>&- 6>&- > "$root/channel.log" 2>&1 & channel=$!
    (exec 4>&- 5>&- 6>&-;watch_parent "$$";kill -KILL "$channel" 2>/dev/null || :) & channel_guard=$!
    jobs="$jobs $channel $channel_guard"
}
