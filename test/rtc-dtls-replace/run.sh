set -eu
cd "$(dirname "$0")/../.."
project=$PWD;view=$(mktemp -d /private/tmp/webtorrent-dtls-view.XXXXXXXX)
trap 'if [ "${KEEP_WORK-no}" = yes ];then printf "DTLS view: %s\n" "$view" >&2;else rm -rf "$view";fi' 0
mkdir "$view/lib" "$view/lib/rtc"
ln -s "$project/test" "$view/test"
for path in "$project/lib/"*;do [ "${path##*/}" = rtc ]||ln -s "$path" "$view/lib/";done
for path in "$project/lib/rtc/"*;do ln -s "$path" "$view/lib/rtc/";done
rm "$view/lib/rtc/browser-dtls.sh" "$view/lib/rtc/browser-proxy.sh"
sed 's/^browser_dtls_tick()/browser_dtls_tick_native()/' lib/rtc/browser-dtls.sh >"$view/lib/rtc/browser-dtls.sh"
cat >>"$view/lib/rtc/browser-dtls.sh" <<'HOOK'
browser_dtls_tick() {
 if [ -f "$root/rotate.request" ];then
  read -r CHANNEL_DTLS_CLIENT <"$root/rotate.request";rm "$root/rotate.request"
  browser_dtls_replace;rm -f "$root/hold-old-data"
 fi
 browser_dtls_tick_native
}
HOOK
awk '
/^\tendpoint=/{print " if [ -f \"$root/hold-old-data\" ]&&[ \"$first\" -eq 23 ];then";print "  printf '\''%s %s\\n'\'' \"${dtls_serial-0}\" \"$(wc -c <\"$udp_dir/body\")\" >>\"$root/old-data-dropped\";return 0";print " fi"}
{print}
' lib/rtc/browser-proxy.sh >"$view/lib/rtc/browser-proxy.sh"
RTC_PROJECT=$view;TRAFFIC_ROOT=$project/test/rtc-dtls-replace;export RTC_PROJECT TRAFFIC_ROOT
"${RTC_METADATA_SHELL-dash}" test/rtc-traffic/run.sh
