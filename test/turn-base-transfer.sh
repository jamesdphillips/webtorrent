wait_file "$work/base/ready" "$worker"
cmp "$work/base/endpoint" "$relay_server/relay/endpoint"
grep ' 1 udp 16777215 .* typ relay raddr .* rport ' "$work/base/host/candidate" >/dev/null
port=$(cut -d: -f3 "$work/peer/peer-endpoint")
"$udp_binary" resolve "${TURN_FIXTURE_PEER_HOST-127.0.0.1}" "$port" >"$work/peer-to"
awk 'BEGIN{printf "%c",23;for(i=1;i<4097;i++)printf "%c",i%256}' >"$work/payload"
queue(){ cat "$work/peer-to" "$2" >"$work/base/out/.next";mv "$work/base/out/.next" "$work/base/out/$1"; }
queue 0 "$work/payload"
until [ ! -f "$work/base/out/0" ];do kill -0 "$worker";sleep .025;done
[ ! -f "$relay_server/relayed" ]
cp "$work/peer-to" "$work/base/consent-peer"
printf '%s\n' "$(($(transport_now "$udp_binary")+30000))" >"$work/base/consent-until"
if [ "${TURN_DF_TEST-support}" = support ] || [ "${TURN_DF_TEST-support}" = redirect ];then
    [ -f "$work/base/session/df" ]
    udp_same_peer "$work/base/session/df" "$relay_server/server-address"
    cp "$work/peer-to" "$work/peer-plain"
    udp_df "$work/peer-plain" "$work/peer-to"
else [ ! -f "$work/base/session/df" ];fi
queue 1 "$work/payload"
wait_file "$work/base/in/0" "$worker"
dd if="$work/base/in/0" bs=1 skip=28 2>/dev/null >"$work/received";cmp "$work/payload" "$work/received"
dd if="$work/payload" bs=1 count=513 2>/dev/null >"$work/second"
[ "${TURN_DF_TEST-support}" != support ] && [ "${TURN_DF_TEST-support}" != redirect ] || cp "$work/peer-plain" "$work/peer-to"
queue 2 "$work/second"
wait_file "$work/base/in/1" "$worker"
dd if="$work/base/in/1" bs=1 skip=28 2>/dev/null >"$work/received";cmp "$work/second" "$work/received"
if [ "${TURN_BASE_EXPIRE-no}" = yes ];then
    printf '0\n' >"$work/base/consent-next";mv "$work/base/consent-next" "$work/base/consent-until"
    queue 3 "$work/second"
    result=0;wait "$worker" || result=$?;worker=
    [ "$result" -eq 143 ] && [ -f "$work/base/consent-stopped" ] || exit 1
else : >"$work/base/stop";wait "$worker";worker=;[ -f "$relay_server/deallocated" ];fi
wait "$peer";peer=
awk '{print $1}' "$relay_server/relayed" >"$work/relay-counts"
printf '4097\n513\n' >"$work/expected-counts";cmp "$work/relay-counts" "$work/expected-counts"
if [ "${TURN_BASE_EXPIRE-no}" = yes ];then printf 'PASS: relay consent expiry stops its owner and prevents a third payload\n'
else printf 'PASS: relay candidate/base identity, pre-consent rejection, binary queue forwarding and allocation deletion\n';fi
address_extra=0
[ "$(cut -d: -f1 "$work/peer/peer-endpoint")" != 6 ]||address_extra=12
if [ "${TURN_DF_TEST-support}" = support ] || [ "${TURN_DF_TEST-support}" = redirect ];then
    printf '1 %s\n0 %s\n' "$((4148+address_extra))" "$((560+address_extra))" >"$work/df-expected"
else printf '0 %s\n0 %s\n' "$((4144+address_extra))" "$((560+address_extra))" >"$work/df-expected";fi
awk '{print $1,$2}' "$relay_server/df-sends" >"$work/df-actual"
cmp "$work/df-expected" "$work/df-actual"
printf 'PASS: TURN DF %s, exact Send indication sizes, flag propagation and normal send reset\n' "${TURN_DF_TEST-support}"
if [ "${TURN_DF_TEST-support}" = redirect ];then
    printf 'sha256 1\nsha256 0\n' >"$work/initial-expected"
    awk 'NR==1||$0!=last{print}{last=$0}' "$work/server/df-requests" >"$work/initial-actual"
    cmp "$work/initial-expected" "$work/initial-actual"
    [ -f "$work/server/redirected" ]
    if udp_same_peer "$work/base/session/df" "$work/server/server-address";then exit 1;fi
    grep -qx 'sha256 1' "$relay_server/df-requests"
    printf 'PASS: redirected allocation reoffers DF and binds capability to the final server\n'
fi
