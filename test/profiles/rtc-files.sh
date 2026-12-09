profile_rtc_manifest() (
 cd "$1"||exit 1
 manifest=$(mktemp "${TMPDIR:-/tmp}/webtorrent-rtc-manifest.XXXXXXXX")||exit 1
 trap 'rm -f "$manifest"' 0
 find bin script src lib data test -type f -exec shasum -a 256 {} + >"$manifest"||exit 1
 LC_ALL=C sort "$manifest"||exit 1
)
profile_rtc_record() {
 fixture_root=$(sed -n 's/^CLI RTC seed files: //p' "$1/run.log")
 case $fixture_root in /*);;*) return 1;;esac
 fixture_name=${fixture_root##*/}
 case $fixture_name in webtorrent-cli-seed.????????) ;;*) return 1;;esac
 fixture_suffix=${fixture_name#webtorrent-cli-seed.}
 case $fixture_suffix in *[!A-Za-z0-9]*) return 1;;esac
 [ -d "$fixture_root" ]&&[ ! -L "$fixture_root" ]||return 1
 [ "$(stat -f %u "$fixture_root")" = "$(id -u)" ]||return 1
 printf '%s\n' "$fixture_root" >"$1/fixture-root"
}
profile_rtc_clean() {
 result=$?;trap '' HUP INT TERM
 if [ -n "$check" ];then
  parent=$(ps -o ppid= -p "$check" 2>/dev/null|tr -d '[:space:]')
  [ "$parent" != "$$" ]||kill -TERM "$check" 2>/dev/null||:
  wait "$check" 2>/dev/null||:
  profile_rtc_record "$folder"||:
 fi
 printf '%s\n' "$result" >"$stage/result"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then
  for record in "$stage/"*/fixture-root;do
   [ -f "$record" ]||continue
   read -r fixture_root <"$record"
   rm -rf "$fixture_root"
  done
  rm -rf "$stage"
 else printf 'Package RTC evidence: %s\n' "$stage" >&2;fi
}
