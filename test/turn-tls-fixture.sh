set -eu
. "$(dirname "$0")/turn-tls-server.sh"
. "$(dirname "$0")/turn-tcp-fixture.sh"
worker=;alternate_listener=;alternate_server=
clean(){
 result=$?;trap '' INT HUP TERM
 tls_test_stop "$worker" "$peer" "$server" "$listener" "$alternate_server" "$alternate_listener"
 turn_socket_close||:;exec 9>&- 6>&-
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'TURN TLS files: %s\n' "$work" >&2;fi
}
printf tls >"$work/config/transport"
printf first.localhost.direct >"$work/config/server-name"
relay_server=$work/alternate-server
mkdir "$relay_server"
ln -s "$udp_binary" "$relay_server/udp"
mkfifo "$work/alternate.in" "$work/alternate.out"
exec 5<>"$work/alternate.out" 4<>"$work/alternate.in"
TLS_KEY_SLOT=alternate nc -l "$control_host" 0 <"$work/alternate.out" >"$work/alternate.in" 9>&- 5>&- 4>&- 2>"$work/alternate-listener.log" &alternate_listener=$!
test_listen_port "$alternate_listener" "$work/alternate.port";read -r alternate_port <"$work/alternate.port"
"$udp_binary" resolve "$control_host" "$alternate_port" >"$relay_server/tcp-server-address"
TURN_FIXTURE_RELIABLE=yes TURN_FIXTURE_MODE=transport "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$relay_server" \
 <"$work/alternate.in" >"$work/alternate.out" 9>&- 5>&- 4>&- 2>"$work/alternate-server.log" &alternate_server=$!
exec 4>&- 5>&-
od -An -v -tu1 "$relay_server/tcp-server-address" | awk -f "$ICE_ROOT/endpoint.awk" >"$work/server/alternate"
[ "${TURN_TLS_NAME-change}" = keep ]||printf '%s' "${TURN_TLS_ALT_NAME-second.localhost.direct}" >"$work/server/alternate-domain"
tls_client_address(){
 wait_file "$work/base/actors" "$worker"
 cp "$work/base/actors" "$work/initial-actors"
 tcp_peer_record "$listener" "$work/server" "$server"
 wait_file "$work/server/redirected" "$worker"
 [ "${TURN_TLS_NAME-change}" = reject ]||tcp_peer_record "$alternate_listener" "$relay_server" "$alternate_server"
 tls_retire_initial
}
