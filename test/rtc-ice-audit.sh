set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-ice-audit.XXXXXXXX)
cases=
clean(){
 result=$?
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then
  for directory in $cases;do rm -rf "$directory";done
  rm -rf "$work"
 else printf 'ICE audit files: %s\n' "$work" >&2;fi
}
trap clean 0
for runner in dash /bin/sh;do
 label=dash;[ "$runner" != /bin/sh ]||label=system
 for mode in default yes;do
  output=$work/$label-$mode.log
  if [ "$mode" = default ];then
   (unset BROWSER_ICE_AUDIT;KEEP_WORK=yes LITE_SHELL=$runner "$runner" test/ice-lite-native.sh) >"$output" 2>&1
  else
   BROWSER_ICE_AUDIT=yes KEEP_WORK=yes LITE_SHELL=$runner "$runner" test/ice-lite-native.sh >"$output" 2>&1
  fi
  directory=$(sed -n 's/^Lite files: //p' "$output")
  case $directory in /private/tmp/webtorrent-ice-lite.*) ;;*) cat "$output" >&2;exit 1;;esac
  [ -d "$directory" ]&&[ -f "$directory/peer/selected" ]
  cases="$cases $directory"
  if [ "$mode" = default ];then
   [ ! -e "$directory/peer/events.audit" ]||{ printf 'FAIL: default audit file exists after successful selected route and peer exit\n' >&2;exit 1; }
  else
   [ -s "$directory/peer/events.audit" ]
   grep -q '^selected ' "$directory/peer/events.audit"
   grep -q '^pair ' "$directory/peer/events.audit"
  fi
  printf 'PASS: %s real selected ICE route, audit %s\n' "$runner" "$mode"
 done
done
