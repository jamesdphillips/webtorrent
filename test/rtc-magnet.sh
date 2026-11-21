set -eu
cd "$(dirname "$0")/.."
rtc_action=${1-info}
rtc_format=${2-v1}
case $rtc_format in v1|v2|hybrid) ;;*) exit 1;;esac
case $rtc_action in info|download) ;;*) exit 1;;esac
. ./test/rtc-magnet-fixture.sh
. ./test/rtc-magnet-exchange.sh
set -- info "$uri"
[ "$rtc_action" != download ] || set -- "$uri" --out "$base/out"
ICE_PEER_SHELL=$peer_shell TMPDIR=$base/cli-tmp/ "$peer_shell" bin/webtorrent "$@" \
    >"$base/cli.out" 2>"$base/cli.err" 9>&- &client=$!
rtc_phase=1;rtc_namespace=rtc-metadata;rtc_magnet_exchange
if [ "$rtc_format" = v2 ];then
    root=$(od -An -v -tx1 "$base/root" | tr -d ' \n')
    set -- "$seed_root"/peers/*/tree-"$root"/1
    [ "$#" -eq 1 ];cmp "$base/layer" "$1"
    set -- "$seed_root"/peers/*/hash-plan
    [ "$#" -eq 1 ]
    [ "$(cat "$1")" = "1 $root 1 0 2 0" ]
fi
if [ "$rtc_action" = download ];then
    rtc_phase=2;rtc_namespace=rtc;rtc_magnet_exchange
fi
wait "$client";client=
wait "$server";server=
[ -f "$base/tracker/listener-complete" ]
if [ "$rtc_action" = info ];then
    jq -e --arg hash "$hash" '.InfoHash==$hash and .Name=="tiny"' "$base/cli.out" >/dev/null
else
    cmp "$seed_root/payload" "$base/out/tiny";[ ! -s "$base/cli.out" ]
    [ "$(cat "$base/tracker/2/uploaded")" -eq 40000 ]
fi
printf 'PASS: CLI WebRTC %s magnet %s, two binary metadata blocks, verified bytes and graceful phase owners\n' "$rtc_format" "$rtc_action"
