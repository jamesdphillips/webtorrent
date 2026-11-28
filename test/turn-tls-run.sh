. "$(dirname "$0")/turn-tls-fixture.sh"
ICE_REQUIRE_CONSENT=yes BASE_CONTROL_PRIORITY=yes "$peer_shell" "$ICE_ROOT/turn-base-worker.sh" \
 "$work/base" "$control_host" 65535 test "$$" "$udp_binary" "$work/config" >"$work/worker.log" 2>&1 9>&- &worker=$!
tls_client_address
if [ "${TURN_TLS_NAME-change}" = reject ];then
 status=0;wait "$worker"||status=$?;worker=
 [ "$status" = 1 ];[ -f "$work/server/redirected" ]
 [ ! -f "$work/base/ready" ];[ ! -f "$relay_server/requests" ]
 grep -Ei 'alert.*(certificate|unknown ca)' "$work/alternate-listener.log" >/dev/null
 tls_no_workers
 printf 'PASS: wrong TLS redirect identity rejects before any target TURN request\n'
 exit 0
fi
wait_file "$work/base/ready" "$worker"
read -r native <"$work/base/actors"
ps -p "$native" -o command= >"$work/native-command"
read -r ignored expected_host expected_port <"$work/base/session/redirect-plan"
expected_name=second.localhost.direct;[ "${TURN_TLS_NAME-change}" != keep ]||expected_name=first.localhost.direct
[ "$(cat "$work/native-command")" = "$work/base/session/connection1/pipe $expected_host $expected_port tls-name dtls_verify dtls_state dtls_receive $expected_name +" ]
for index in 1 3;do
 retired=$(sed -n "${index}p" "$work/initial-actors")
 if kill -0 "$retired" 2>/dev/null;then exit 1;fi
done
[ "$(sed -n '2p' "$work/initial-actors")" = "$(sed -n '2p' "$work/base/actors")" ]
[ -f "$work/server/redirected" ];[ "$(cat "$work/base/transport")" = tls ]
. "$ICE_ROOT/turn-base-transfer.sh"
while read -r actor;do if kill -0 "$actor" 2>/dev/null;then exit 1;fi;done <"$work/base/actors"
tls_no_workers
printf 'PASS: native trusted TLS redirect %s retains the selected reference name, retires old helpers and verifies both payloads\n' "${TURN_TLS_NAME-change}"
