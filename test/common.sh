set -eu
[ -n "${WEBTORRENT_ENGINE:-}" ] || { printf 'Set WEBTORRENT_ENGINE explicitly for legacy-engine tests.\n' >&2; exit 1; }
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-test.XXXXXXXX")
TMPDIR=$work/tmp
export TMPDIR LC_ALL=C
mkdir "$TMPDIR"
seeder= tracker= server= cli= guard=
stop() {
    [ -n "$1" ] || return 0
    kill "$1" 2>/dev/null || :
    wait "$1" 2>/dev/null || :
}
clean() {
    for pid in "$guard" "$cli" "$seeder" "$tracker" "$server"; do stop "$pid"; done
    if [ "${KEEP_WORK:-no}" = yes ]; then printf 'Test files: %s\n' "$work" >&2
    else rm -rf "$work"
    fi
}
trap clean 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
watch() (
    tick=
    trap 'stop "$tick"; exit' TERM INT HUP
    sleep 30 & tick=$!
    wait "$tick" && kill "$1" 2>/dev/null
)
run() {
    expected=$1
    shift
    dash "$ROOT/bin/webtorrent" "$@" >"$work/actual" 2>"$work/error" & cli=$!
    watch "$cli" & guard=$!
    status=0
    wait "$cli" || status=$?
    cli=
    stop "$guard"; guard=
    if [ "$status" -ne "$expected" ]; then cat "$work/error" >&2; exit 1; fi
    [ "$(find "$TMPDIR" -print | wc -l)" -eq 1 ] || exit 1
}
ready() {
    tries=0
    until nc -z 127.0.0.1 "$1" 2>/dev/null; do
        tries=$((tries + 1))
        [ "$tries" -lt 10 ] || { cat "$work/seed.log" >&2; exit 1; }
        sleep 1
    done
}
seed() {
    stop "$seeder"
    aria2c --no-conf --enable-dht=false --enable-dht6=false \
        --check-integrity=true --seed-ratio=0 --seed-time=10 --listen-port="$peer_port" \
        --dir="$work/seed" "$work/file.torrent" >"$work/seed.log" 2>&1 & seeder=$!
    ready "$peer_port"
}
torrent() {
    { printf 'd8:announce%s:%s4:info' "${#announce}" "$announce"
      cat "$work/info"
      printf e
    } >"$work/file.torrent"
}
