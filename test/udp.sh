set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-udp.XXXXXXXX")
left= right=
clean() {
    for pid in "$left" "$right"; do
        [ -n "$pid" ] || continue
        kill "$pid" 2>/dev/null || :
        wait "$pid" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap clean 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
bin/webtorrent-build-transport "$work/pipe"
port=$((40000 + $$ % 10000))
other=$((port + 1))
mkfifo "$work/left.in" "$work/right.in"
exec 7<>"$work/left.in" 8<>"$work/right.in"
"$work/pipe" 127.0.0.1 "$other" - dtls_verify dtls_state dtls_receive - 127.0.0.1 "$port" \
    <"$work/left.in" >"$work/left.out" 7>&- 8>&- & left=$!
"$work/pipe" 127.0.0.1 "$port" - dtls_verify dtls_state dtls_receive - 127.0.0.1 "$other" \
    <"$work/right.in" >"$work/right.out" 7>&- 8>&- & right=$!
sleep 1
wait_size() {
    tries=0
    until [ "$(wc -c < "$1")" -ge "$2" ]; do
        tries=$((tries + 1))
        [ "$tries" -lt 8 ] && kill -0 "$left" && kill -0 "$right" || exit 1
        sleep 1
    done
}
# Distinct datagrams must stay distinct even when the pipe holds both at once.
printf '\004\000\000\000\000\377\012\015\001\000\000\000X' >"$work/sent"
cat "$work/sent" >&7
wait_size "$work/right.out" 13
cmp "$work/sent" "$work/right.out"
printf '\004\000\000\000pong' >"$work/reply"
cat "$work/reply" >&8
wait_size "$work/left.out" 8
cmp "$work/reply" "$work/left.out"
exec 7>&- 8>&-
wait "$left"; left=
wait "$right"; right=
status=0
printf '\000\000\000\000' | "$work/pipe" 127.0.0.1 "$port" - \
    dtls_verify dtls_state dtls_receive - >"$work/bad" || status=$?
[ "$status" -eq 4 ] && [ ! -s "$work/bad" ]
status=0
"$work/pipe" 127.0.0.1 "$port" -- dtls_verify dtls_state dtls_receive - \
    3</dev/null 4</dev/null >"$work/bad" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/bad" ]
printf 'PASS: bound OS UDP pipes, datagram boundaries, binary bytes, reply, bad frame\n'
