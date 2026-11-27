. "$(dirname "$0")/dtls-fixture.sh"
cp "/private/tmp/webtorrent-cipher-probe._zos5g6g/client" "$work/client"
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
        5>"$work/cipher" 8>&- 9>&- >"$work/actual" & client=$!
    wait_size "$work/actual" 4
    cmp "$work/notice" "$work/actual"
    [ "$(wc -c <"$work/cipher")" -eq 4 ]
    printf '%s cipher/version: ' "$mode";od -An -tx2 "$work/cipher"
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
