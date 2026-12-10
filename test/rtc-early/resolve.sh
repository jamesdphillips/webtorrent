# Hold only the candidate DNS provider call; clocks and socket commands stay native.
early_dns_hold(){
 cp "$work/a/udp" "$work/a/udp.native"
 cat >"$work/a/resolver-wrapper" <<'WRAPPER'
#!/bin/sh
set -eu
dir=$(CDPATH= cd -- "$(dirname "$0")"&&pwd)
if [ "${1-}" = resolve ]&&[ "${2-}" = early-fixture.local ];then
 nap=
 clean(){ trap '' HUP INT TERM;[ -z "$nap" ]||{ kill "$nap" 2>/dev/null||:;wait "$nap" 2>/dev/null||:; }; }
 trap clean 0
 trap 'exit 143' HUP INT TERM
 : >"$dir/../dns-held"
 until [ -f "$dir/../dns-release" ];do sleep .025 &nap=$!;wait "$nap"||exit;nap=;done
 IFS= read -r selected_host <"$dir/../early-host"
 case $selected_host in 127.0.0.1|::1) ;;*) exit 1;;esac
 shift 2
 exec "$dir/udp.native" resolve "$selected_host" "$@"
fi
exec "$dir/udp.native" "$@"
WRAPPER
 chmod 755 "$work/a/resolver-wrapper"
 mv "$work/a/resolver-wrapper" "$work/a/udp"
 awk '$1~/^a=candidate:/{$5="early-fixture.local"}{print}' "$work/b/answer.sdp" >"$work/a/answer.sdp"
 : >"$work/a/remote-answer-ready"
 early_wait "$work/dns-held" "$left"
 [ ! -f "$work/a/remote-ready" ]
}
