set -eu
cd "$(dirname "$0")/.."
base=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-record-snapshot.XXXXXXXX")
clean() {
 result=$?;trap - 0
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"||result=1
 else printf 'Record snapshot files: %s\n' "$base" >&2;fi
 exit "$result"
}
trap clean 0
trap 'exit 143' HUP INT TERM
for runner in dash /bin/sh;do
 label=dash;[ "$runner" != /bin/sh ]||label=system
 for mode in empty partial unterminated stats stable wrong-flags wrong-queue callback-fail deadline owner io wc-fail awk-fail;do
  output=$base/$label-$mode;status=0
  "$runner" test/rtc-record-snapshot/check.sh "$mode" "$output" >"$base/$label-$mode.log" 2>&1||status=$?
  wanted=0;pumps=1
  case $mode in
   stable) pumps=0 ;;
   wrong-flags|wrong-queue) wanted=1;pumps=0;[ -f "$output/copied" ] ;;
   callback-fail) wanted=1 ;;
   deadline|owner|io|wc-fail|awk-fail) wanted=1;pumps=0 ;;
  esac
  [ "$status" = "$wanted" ]
  [ "$(wc -l <"$output/pumps")" -eq "$pumps" ]
  if [ "$wanted" = 0 ];then [ -f "$output/returned" ];else [ ! -f "$output/returned" ];fi
  printf 'PASS: %s %s record snapshot status%s pumps%s\n' "$label" "$mode" "$status" "$pumps"
 done
done
