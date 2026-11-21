# One configured server per host family; each transaction owns this base socket.
srflx_gather() {
    [ -n "${BROWSER_STUN_ENDPOINTS-}" ] || return 0
    . "$LIB_DIR/ice/check.sh"
    . "$ICE_ROOT/srflx-record.sh"
    ice_check_awk -v base_endpoint="$(cat "$base/endpoint")" -f "$ICE_ROOT/srflx-server.awk" \
        "$BROWSER_STUN_ENDPOINTS" >"$base/gather-server" || return 1
    [ -s "$base/gather-server" ] || return 0
    read -r gather_endpoint gather_host gather_port <"$base/gather-server" || return 1
    "$udp_binary" resolve "$gather_host" "$gather_port" >"$base/gather-to" || return 1
    gather_nonce=$(openssl rand -hex 12) || return 1
    ice_check_awk -v mode=request -v nonce="$gather_nonce" -f "$ICE_ROOT/srflx-wire.awk" \
        /dev/null >"$base/gather-request" || return 1
    gather_count=0;gather_due=$(transport_now "$udp_binary");gather_delay=500
    while :;do
        [ ! -f "$base/stop" ] || return 1
        gather_now=$(transport_now "$udp_binary") || return 1
        if [ "$gather_now" -ge "$gather_due" ];then
            [ "$gather_count" -lt 7 ] || break
            udp_send "$base/gather-to" "$base/gather-request" || return 1
            gather_count=$((gather_count+1))
            gather_due=$((gather_now+gather_delay))
            gather_delay=$((gather_delay*2))
            [ "$gather_count" -ne 7 ] || gather_due=$((gather_now+8000))
            printf '%s %s\n' "$gather_count" "$gather_now" >>"$base/gather-sent" || return 1
        fi
        udp_timeout 100 || return 1
        if udp_receive;then
            if udp_same_peer "$udp_dir/from" "$base/gather-to";then
                od -An -v -tu1 "$udp_dir/body" >"$base/gather-bytes" || return 1
                if ice_check_awk -v nonce="$gather_nonce" -f "$ICE_ROOT/srflx-wire.awk" \
                    "$base/gather-bytes" >"$base/gather-result";then
                    srflx_record || return 1
                    case $(cat "$base/gather-result") in
                        MAPPED\ *) gather_keepalive_due=$((gather_now+15000));: >"$base/gather-bound";;
                    esac
                    return 0
                fi
            fi
            first=$(od -An -N1 -tu1 "$udp_dir/body") || return 1
            first=${first:-0};base_input_queue || return 1
        else gather_status=$?;[ "$gather_status" -eq 2 ] || return 1;fi
    done
    : >"$base/gather-timeout"
}
