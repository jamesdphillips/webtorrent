. "$(dirname "$0")/dtls-fixture.sh"
printf '\377\377\377\377' >"$work/notice"
mkfifo "$work/server.in" "$work/client.in"
exec 9<>"$work/server.in"
wait_size() {
    tries=0
    until [ "$(wc -c <"$1")" -ge "$2" ];do
        tries=$((tries+1));[ "$tries" -lt 40 ] && kill -0 "$client" || exit 1
        sleep .2
    done
}
for mode in ordinary bound;do
    : >"$work/server.out"
    "$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
        -key "$work/key.pem" -Verify 1 -verify_return_error -CAfile "$work/client.pem" \
        -quiet <"$work/server.in" >"$work/server.out" 2>"$work/server.err" 9>&- & server=$!
    sleep 1
    exec 8<>"$work/client.in"
    set -- 127.0.0.1 "$port" dtls_configure dtls_verify dtls_state dtls_receive probe
    if [ "$mode" = bound ];then set -- "$@" 127.0.0.1 "$((port+1))";fi
    "$work/client" "$@" + <"$work/client.in" 3<"$work/identity.p12" 4<"$fingerprint" \
        5>"$work/maximum" 8>&- 9>&- >"$work/actual" & client=$!
    wait_size "$work/actual" 4
    cmp "$work/notice" "$work/actual"
    [ "$(wc -c <"$work/maximum")" -eq 4 ]
    printf '%s DTLS maximum: ' "$mode"
    od -An -tu4 "$work/maximum"
    sleep .3
    cmp "$work/notice" "$work/actual"
    printf '\004\000\000\000ping' >&8
    wait_size "$work/server.out" 4
    [ "$(cat "$work/server.out")" = ping ]
    printf pong >&9
    wait_size "$work/actual" 12
    cp "$work/notice" "$work/expected"
    printf '\004\000\000\000pong' >>"$work/expected"
    cmp "$work/expected" "$work/actual"
    exec 8>&-
    wait "$client";client=
    kill "$server";wait "$server" 2>/dev/null || :;server=
done
"$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet <"$work/server.in" >"$work/reject.out" 2>"$work/reject.err" 9>&- & server=$!
sleep 1
dd if=/dev/zero bs=32 count=1 >"$work/wrong" 2>/dev/null
result=0
"$work/client" 127.0.0.1 "$port" dtls_configure dtls_verify dtls_state dtls_receive probe + \
    3<"$work/identity.p12" 4<"$work/wrong" 5>"$work/rejected.maximum" >"$work/rejected" || result=$?
[ "$result" -eq 3 ] && [ ! -s "$work/rejected" ] && [ ! -s "$work/rejected.maximum" ]
result=0
"$work/client" 127.0.0.1 "$port" - dtls_verify dtls_state dtls_receive - bad \
    >"$work/invalid" || result=$?
[ "$result" -eq 1 ] && [ ! -s "$work/invalid" ]
printf 'PASS: opt-in authenticated DTLS ready notice, payload order, bound mode and rejected pin\n'

"$work/client" 127.0.0.1 "$port" - dtls_verify dtls_state dtls_receive - + \
    </dev/null 5>"$work/raw.maximum" >"$work/raw.ready"
[ "$(wc -c <"$work/raw.maximum")" -eq 4 ]
cmp "$work/notice" "$work/raw.ready"
printf 'Raw UDP maximum: ';od -An -tu4 "$work/raw.maximum"
"$work/client" 127.0.0.1 "$port" - dtls_verify dtls_state dtls_receive - \
    </dev/null 5>"$work/no-notify.maximum" >"$work/no-notify.ready"
[ ! -s "$work/no-notify.maximum" ] && [ ! -s "$work/no-notify.ready" ]
