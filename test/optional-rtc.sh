set -eu
cd "$(dirname "$0")/.."
project=$PWD
work=$(mktemp -d /private/tmp/webtorrent-optional-rtc.XXXXXXXX)
clean(){
 result=$?
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Optional RTC files: %s\n' "$work" >&2;fi
}
trap clean 0
mkdir "$work/project"
for name in bin script src lib test;do cp -R "$name" "$work/project/$name";done
ln -s "$project/../shcc-cli" "$work/shcc-cli"
cd "$work/project"
for name in rtc sctp ice dtls ws;do rm -rf "lib/$name";done
for name in rtc sctp ice dtls ws;do [ ! -e "lib/$name" ];done
dash test/library.sh
for runner in dash /bin/sh;do
 SEED_POOL_SHELL=$runner "$runner" test/seed-concurrent.sh
done
printf 'PASS: physical WebRTC exclusion retains library isolation/resume and both-shell concurrent magnet/TCP seed transfers\n'
