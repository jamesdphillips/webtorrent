set -eu
[ "$#" = 0 ]||exit 2
cd "$(dirname "$0")/.."
project=$PWD
bundle=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-profile-rtc.XXXXXXXX")
child=
clean(){
 result=$?;trap '' HUP INT TERM
 if [ -n "$child" ];then
  parent=$(ps -o ppid= -p "$child" 2>/dev/null|tr -d '[:space:]')
  [ "$parent" != "$$" ]||kill -TERM "$child" 2>/dev/null||:
  wait "$child" 2>/dev/null||:
 fi
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$bundle"
 else printf 'Packaged RTC bundle: %s\n' "$bundle" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
. "$project/test/profiles/rtc-files.sh"
profile_rtc_manifest "$project" >"$bundle/publisher-before.sha256"
git rev-parse HEAD >"$bundle/revision" 2>/dev/null||printf 'unknown\n' >"$bundle/revision"
XDG_CACHE_HOME=$bundle/publisher-cache dash "$project/script/package-profile" full "$bundle/full.tar" &child=$!
result=0;wait "$child"||result=$?;child=
[ "$result" = 0 ]||exit "$result"
TMPDIR=$bundle dash "$project/test/profiles/rtc.sh" "$bundle/full.tar" "$project" &child=$!
result=0;wait "$child"||result=$?;child=
[ "$result" = 0 ]||exit "$result"
profile_rtc_manifest "$project" >"$bundle/publisher-after.sha256"
cmp "$bundle/publisher-before.sha256" "$bundle/publisher-after.sha256"
