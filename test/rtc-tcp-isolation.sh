set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-isolation.XXXXXXXX)
one= two= root_one= root_two=
clean(){
 result=$?;trap '' HUP INT TERM
 stop_children "$one" "$two"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$root_one" "$root_two" "$work"
 else printf 'TCP isolation files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
KEEP_WORK=yes ICE_PEER_SHELL=dash RTC_METADATA_SHELL=dash dash test/rtc-tcp-download.sh >"$work/one.log" 2>&1 &one=$!
KEEP_WORK=yes ICE_PEER_SHELL=/bin/sh RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-tcp-download.sh >"$work/two.log" 2>&1 &two=$!
result=0;wait "$one"||result=$?;one=
[ "$result" = 0 ]||{ cat "$work/one.log";exit 1; }
result=0;wait "$two"||result=$?;two=
[ "$result" = 0 ]||{ cat "$work/two.log";exit 1; }
root_one=$(sed -n 's/^RTC magnet files: //p' "$work/one.log")
root_two=$(sed -n 's/^RTC magnet files: //p' "$work/two.log")
for isolated_root in "$root_one" "$root_two";do
 case $isolated_root in /tmp/webtorrent-rtc-magnet.*|/private/tmp/webtorrent-rtc-magnet.*) ;;*) exit 1;;esac
 [ -d "$isolated_root" ]
done
[ "$root_one" != "$root_two" ]
for phase in 1 2;do
 for side in client answer;do
  first_path=$(cat "$root_one/tracker/$phase/$side-tcp-path")
  second_path=$(cat "$root_two/tracker/$phase/$side-tcp-path")
  [ -n "$first_path" ]&&[ -n "$second_path" ]&&[ "$first_path" != "$second_path" ]
 done
 [ "$(cat "$root_one/tracker/$phase/client-owner.status")" = 0 ]
 [ "$(cat "$root_two/tracker/$phase/client-owner.status")" = 0 ]
done
[ "$(cat "$root_one/tracker/2/uploaded")" = 40000 ]
[ "$(cat "$root_two/tracker/2/uploaded")" = 40000 ]
printf 'PASS: concurrent dash/system TCP-only CLI pairs use distinct owned paths, verify both40000-byte payloads and retire phase owners\n'
