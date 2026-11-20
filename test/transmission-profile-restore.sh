set -eu
cd "$(dirname "$0")/.."
. ./test/transmission-profile.sh
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-profile-restore.XXXXXXXX")
domain=pub.phillips.james.webtorrent-test.$$.${work##*.}
relaunch=;unrelated=
trap 'stop_children "$relaunch" "$unrelated";defaults delete "$domain" >/dev/null 2>&1 || :;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
if defaults read "$domain" >/dev/null 2>&1;then exit 1;fi
defaults write "$domain" Original -string 'owner value'
defaults write "$domain" Required -bool true
defaults write "$domain" Nested -dict Name 'two words'
defaults write "$domain" Bytes -data 00ff
defaults export "$domain" "$work/before.plist" >/dev/null
defaults write "$domain" Added -bool false
defaults write "$domain" Original -string changed
interop_restore "$domain" "$work/before.plist" "$work/after.plist"
[ "$(defaults read "$domain" Original)" = 'owner value' ]
if defaults read "$domain" Added >/dev/null 2>&1;then exit 1;fi
interop_restore "$domain" "$work/before.plist" "$work/after.plist"
printf 'invalid plist\n' > "$work/invalid.plist"
if interop_restore "$domain" "$work/invalid.plist" "$work/after.plist" >/dev/null 2>&1;then exit 1;fi
defaults export "$domain" - > "$work/current.plist"
cmp "$work/after.plist.before" "$work/current.plist"
app_root=$work;app_binary=/bin/sleep
mkdir "$work/seed-profile"
(exec 9<>"$work/seed-profile/lock";exec /bin/sleep 60) & relaunch=$!
/bin/sleep 60 & unrelated=$!
tries=0
until /usr/sbin/lsof -t "$work/seed-profile/lock" >/dev/null 2>&1;do
    tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$relaunch";sleep .1
done
interop_stop_profiles
result=0;wait "$relaunch" || result=$?;relaunch=
[ "$result" -gt 128 ]
kill -0 "$unrelated"
printf 'PASS: restore removes added keys, preserves typed values across plist formats, rejects bad backups and stops only private-profile relaunches\n'
