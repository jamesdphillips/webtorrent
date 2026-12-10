fixture_allocate() {
    if fixture_df_allocate;then return;fi
    turn_awk -v relay_family="$relay_family" -f /dev/stdin "$turn_dir/bytes" <<'AWK'
{for(i=1;i<=NF;i++)b[++n]=$i}
END{exit !(turn_layout(b,n,a)&&be_get(b,a[25]+2,2)==4&&b[a[25]+4]==17&&b[a[23]+4]==(relay_family==6?2:1))}
AWK
    if [ -s "$root/alternate" ];then fixture_redirect;return;fi
    client_endpoint=$(od -An -v -tu1 "$udp_dir/from" | awk -f "$ICE_ROOT/endpoint.awk") || return 1
    printf '13 00000258\n' >"$root/response-attributes"
    turn_xor_attribute "$relay_endpoint" "$request_transaction" 22 >>"$root/response-attributes" || return 1
    turn_xor_attribute "$client_endpoint" "$request_transaction" 32 >>"$root/response-attributes" || return 1
    if [ "${TURN_FIXTURE_RELIABLE-no}" = yes ];then allocated=yes;fixture_response 2 sha256;return;fi
    if [ ! -f "$root/first-signed-request" ];then
        cp "$udp_dir/body" "$root/first-signed-request" || return 1
        fixture_packet 2 sha256 || return 1
        cat "$root/client-to" "$root/response" >"$root/relay/out/.next" && \
            mv "$root/relay/out/.next" "$root/relay/out/$relay_out" || return 1
        relay_out=$(((relay_out+1)%32))
        od -An -v -tu1 "$root/response" >"$root/response-bytes" || return 1
        turn_awk -f /dev/stdin "$root/response-bytes" >"$root/bad-response" <<'AWK'
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
    if(!turn_layout(b,n,a))exit 1
    b[a[28]+4]=(b[a[28]+4]+1)%256
    be_put(b,a[32808]+4,xor32(crc32(b,a[32808]-1,3988292384,0),1398035790),4)
    for(i=1;i<=n;i++)printf "%c",b[i]
}
AWK
        udp_send "$root/client-to" "$root/bad-response" || return 1
        fixture_response 2 no || return 1
        : >"$root/forged-replies";return
    fi
    cmp "$udp_dir/body" "$root/first-signed-request" || return 1
    : >"$root/allocate-retransmission"
    allocated=yes;fixture_response 2 sha256
}
fixture_permission() {
    case $turn_peer in 4:7f000001:*:0|6:00000000000000000000000000000001:*:0) ;;*) return 1;;esac
    [ "${turn_peer%%:*}" = "$relay_family" ] || return 1
    printf '%s\n' "$turn_peer" >"$root/permission"
    : >"$root/response-attributes";fixture_response 2 sha256
}
fixture_refresh() {
    if [ "${TURN_FIXTURE_MODE-check}" != transport ] && [ ! -f "$root/stale-issued" ];then
        tries=0
        until [ -f "$root/relay/in/$relay_in" ];do
            tries=$((tries+1));[ "$tries" -lt 500 ] || return 1
            kill -0 "$relay" || return 1;sleep .01
        done
        fixture_relay_in || return 1
        printf '%s\n' "$request_transaction" >"$root/stale-issued"
        fixture_nonce=$(printf 'obMatJos2gAAAfresh' | od -An -v -tx1 | tr -d ' \n')
        fixture_challenge 00000426 sha256;return
    fi
    [ ! -s "$root/stale-issued" ] || [ "$request_transaction" != "$(cat "$root/stale-issued")" ] || return 1
    printf '%s\n' "$turn_lifetime" | awk '{printf "13 %08x\n",$1}' >"$root/response-attributes"
    fixture_response 2 sha256 || return 1
    if [ "$turn_lifetime" = 0 ];then : >"$root/deallocated";else : >"$root/refreshed";fi
}
fixture_send() {
    [ "$allocated" = yes ] && [ -s "$root/permission" ] && [ "$turn_have_data" = yes ] || return 1
    case $turn_peer in 4:7f000001:*:0|6:00000000000000000000000000000001:*:0) ;;*) return 1;;esac
    [ "${turn_peer%%:*}" = "$relay_family" ] || return 1
    allowed_peer=$(cat "$root/permission") || return 1
    [ "${turn_peer%:*:*}" = "${allowed_peer%:*:*}" ] || return 1
    printf '%s\n' "$turn_peer" | turn_awk -v base_endpoint="$turn_peer" -f "$ICE_ROOT/srflx-server.awk" >"$root/peer-plan" || return 1
    read -r peer_endpoint peer_host peer_port <"$root/peer-plan" || return 1
    "$udp_binary" resolve "$peer_host" "$peer_port" >"$root/peer-to" || return 1
    fixture_df_send || return 1
    printf '%s\n' "$turn_data" | turn_unhex >"$root/peer-data" || return 1
    [ ! -f "$root/relay/out/$relay_out" ] || return 1
    cat "$root/peer-to" "$root/peer-data" >"$root/relay/out/.next" && \
        mv "$root/relay/out/.next" "$root/relay/out/$relay_out" || return 1
    relay_out=$(((relay_out+1)%32))
}
