. "$(dirname "$0")/dtls-fixture.sh"
. ./lib/core/children.sh
. ./lib/core/clock.sh
. ./test/listen-port.sh
mkfifo "$work/capture.in"
exec 9<>"$work/capture.in"
nc -l 127.0.0.1 0 <"$work/capture.in" >"$work/hello" 9>&- &server=$!
test_listen_port "$server" "$work/port";read -r port <"$work/port"
"$work/client" 127.0.0.1 "$port" tls-name dtls_verify dtls_state dtls_receive relay.invalid \
    </dev/null >"$work/output" 9>&- &client=$!
limit=$(($(transport_now "$work/client")+8000))
while :;do
    od -An -v -tu1 "$work/hello" >"$work/hello.bytes"
    if awk -f lib/core/bytes.awk -f test/tls-name.awk "$work/hello.bytes" >"$work/name";then break;fi
    kill -0 "$client";[ "$(transport_now "$work/client")" -lt "$limit" ];sleep .025
done
[ "$(cat "$work/name")" = relay.invalid ]
stop_children "$client" "$server";client=;server=
# Bundled LibreSSL accepts a numeric port; reuse the owned probe's port.
"$dtls_openssl" s_server -accept "$port" -cert "$work/cert.pem" -key "$work/key.pem" \
    -quiet <"$work/capture.in" >"$work/server.out" 9>&- 2>"$work/server.err" &server=$!
test_listen_port "$server" "$work/port";read -r port <"$work/port"
status=0
"$work/client" 127.0.0.1 "$port" tls-name dtls_verify dtls_state dtls_receive relay.invalid \
    </dev/null 3<"$work/identity.p12" 4<"$fingerprint" >"$work/rejected" || status=$?
[ "$status" = 3 ] && [ ! -s "$work/rejected" ]
grep -Ei 'alert.*(certificate|unknown ca)' "$work/server.err" >/dev/null
exec 9>&-
printf 'PASS: numeric-IP TLS sends the distinct peer name and retains OS trust despite DTLS credentials\n'
