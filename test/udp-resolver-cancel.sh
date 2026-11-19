set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-udp-resolver.XXXXXXXX")
worker=
trap '[ -z "$worker" ] || { kill "$worker" 2>/dev/null || :;wait "$worker" 2>/dev/null || :; };rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
dash bin/webtorrent-build-datagram "$work/real"
REAL_DATAGRAM=$work/real;RESOLVER_MARK=$work/resolver
export REAL_DATAGRAM RESOLVER_MARK
{
    printf '#!/bin/sh\n'
    printf 'if [ "$1" = resolve ];then printf "%%s\\n" "$$" > "$RESOLVER_MARK";exec sleep 30;fi\n'
    printf 'exec "$REAL_DATAGRAM" "$@"\n'
} > "$work/datagram"
chmod +x "$work/datagram"
. "$LIB_DIR/tracker/udp.sh"
udp_task udp://example.invalid:6881/announce 0 0 0 6881 30 "$work/interval" > "$work/out" 2> "$work/error" & worker=$!
tries=0
until [ -s "$work/resolver" ];do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
resolver_pid=$(cat "$work/resolver")
kill "$worker";wait "$worker" 2>/dev/null || :;worker=
if kill -0 "$resolver_pid" 2>/dev/null;then exit 1;fi
[ ! -s "$work/out" ]
printf 'PASS: cancellation stops an owned UDP DNS resolver before announce\n'
