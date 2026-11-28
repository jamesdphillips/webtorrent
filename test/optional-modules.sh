set -eu
cd "$(dirname "$0")/.."
project=$PWD
work=$(mktemp -d /private/tmp/webtorrent-optional-modules.XXXXXXXX)
clean(){
 result=$?
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Optional module files: %s\n' "$work" >&2;fi
}
trap clean 0
mkdir "$work/project"
for name in bin script src lib test;do cp -R "$name" "$work/project/$name";done
ln -s "$project/../shcc-cli" "$work/shcc-cli"
cd "$work/project"
for name do
 case $name in rtc|sctp|ice|dtls|ws|dht|utp) ;;*) exit 1;;esac
 rm -rf "lib/$name"
 [ ! -e "lib/$name" ]
done
dash test/library.sh
for runner in dash /bin/sh;do
 SEED_POOL_SHELL=$runner "$runner" test/seed-concurrent.sh
 if [ "${OPTIONAL_TEST_UTP-no}" = yes ];then
  SEED_SECOND_TRANSPORT=utp SEED_POOL_SHELL=$runner "$runner" test/seed-concurrent.sh
 fi
done
printf 'PASS: physical module exclusion retains library isolation/resume and both-shell concurrent magnet seed transfers\n'
