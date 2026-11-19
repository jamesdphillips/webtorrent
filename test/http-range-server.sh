set -eu
port=$1; root=$2; body=$2; mode=$3; log=$4
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-range-server.XXXXXXXX")
child= writer=
cleanup() {
    for pid in "$writer" "$child"; do [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; }; done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -k -l 127.0.0.1 "$port" < "$work/out" > "$work/in" 3>&- & child=$!
cr=$(printf '\r'); offset=0; range=no
while IFS= read -r line; do
    case $line in
        GET\ *) offset=0; range=no
            if [ -d "$root" ]; then request=${line#GET }; request=${request%% *}; body=$root/${request##*/}; fi ;;
        Range:\ bytes=*) offset=${line#Range: bytes=}; offset=${offset%%-*}; range=yes ;;
        "$cr")
            total=$(wc -c < "$body")
            printf '%s %s\n' "$mode" "$offset" >> "$log"
            status='200 OK'; header=
            if [ "$range" = yes ] && [ "$mode" != ignore ]; then
                status='206 Partial Content'
                header="Content-Range: bytes $offset-$((total-1))/$total"
            else offset=0
            fi
            printf 'HTTP/1.1 %s\r\nContent-Length: %s\r\n' "$status" "$((total-offset))" >&3
            [ -z "$header" ] || printf '%s\r\n' "$header" >&3
            printf 'Connection: close\r\n\r\n' >&3
            [ "$mode:$range" != ignore:yes ] || continue
            if [ "$mode" = partial ] || [ "$mode" = stall ]; then
                dd if="$body" bs=1 count=10000 2>/dev/null >&3 & writer=$!
                wait "$writer" || exit 1; writer=
                [ "$mode" != stall ] || continue
                sleep .1
                exit 0
            fi
            dd if="$body" bs=1 skip="$offset" 2>/dev/null > "$work/body"
            if [ "$mode:$range" = corrupt-range:yes ] || [ "$mode" = corrupt ]; then
                printf X | dd of="$work/body" bs=1 seek=1 conv=notrunc 2>/dev/null
            fi
            cat "$work/body" >&3 & writer=$!
            wait "$writer" || exit 1; writer= ;;
    esac
done < "$work/in"
