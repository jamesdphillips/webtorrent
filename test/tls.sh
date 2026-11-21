# TLS must use OS trust even when a matching DTLS identity and pin are supplied.
. "$(dirname "$0")/dtls-fixture.sh"
mkfifo "$work/server.in"
exec 9<>"$work/server.in"
"$dtls_openssl" s_server -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet <"$work/server.in" >"$work/server.out" \
    2>"$work/server.err" 9>&- & server=$!
sleep 1
status=0
"$work/client" 127.0.0.1 "$port" tls dtls_verify dtls_state dtls_receive probe \
    </dev/null 3<"$work/identity.p12" 4<"$fingerprint" >"$work/rejected" || status=$?
[ "$status" -eq 3 ] && [ ! -s "$work/rejected" ]
grep -Ei 'alert.*(certificate|unknown ca)' "$work/server.err" >/dev/null
printf 'PASS: OS TLS rejects a local untrusted certificate despite matching DTLS pin\n'
