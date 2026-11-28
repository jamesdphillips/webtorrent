set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-identity-dead.XXXXXXXX)
trap 'rm -rf "$work"' 0
sed -n '/^browser_dtls_tick()/,$p' lib/rtc/browser-dtls.sh >"$work/tick.sh"
. "$work/tick.sh"
for mode in old pending ready plain;do
 root=$work/$mode;restart_stage=$root/stage;mkdir "$root" "$restart_stage"
 dtls_replacing=no
 [ "$mode" = plain ]||: >"$root/identity-transition"
 case $mode in pending) dtls_replacing=yes;: >"$restart_stage/identity-started";;ready) : >"$restart_stage/identity-started";;esac
 (exit 3) &client=$!
 tries=0
 while kill -0 "$client" 2>/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
 status=0;browser_dtls_tick||status=$?
 if [ "$mode" = old ];then
  [ "$status" = 0 ];[ ! -f "$root/client.status" ];wait "$client"||:
 else
  [ "$status" = 1 ]||{ printf 'FAIL: dead %s DTLS returned%s instead of terminating\n' "$mode" "$status" >&2;exit 1; };[ "$(cat "$root/client.status")" = 3 ]
 fi
done
printf 'PASS: old DTLS failure may await negotiated handoff; pending, ready-new and ordinary DTLS failures terminate with native status3\n'
