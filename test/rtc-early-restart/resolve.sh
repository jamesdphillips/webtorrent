restart_dns_hold(){
 cp "$contact/udp" "$contact/udp.native"
 cat >"$contact/resolve-wrapper" <<'WRAPPER'
#!/bin/sh
set -eu
dir=$(CDPATH= cd -- "$(dirname "$0")"&&pwd)
if [ "${1-}" = resolve ]&&[ "${2-}" = early-restart.local ];then
 nap=
 clean(){ trap '' HUP INT TERM;[ -z "$nap" ]||{ kill "$nap" 2>/dev/null||:;wait "$nap" 2>/dev/null||:; }; }
 trap clean 0;trap 'exit 143' HUP INT TERM
 : >"$dir/../restart-dns-held"
 until [ -f "$dir/../restart-dns-release" ];do sleep .025 &nap=$!;wait "$nap"||exit;nap=;done
 shift 2;exec "$dir/udp.native" resolve 127.0.0.1 "$@"
fi
exec "$dir/udp.native" "$@"
WRAPPER
 chmod 755 "$contact/resolve-wrapper";mv "$contact/resolve-wrapper" "$contact/udp"
 awk '$1~/^a=candidate:/{$5="early-restart.local"}{print}' "$answer/restart.out.sdp" >"$base/answer-dns.sdp"
}
