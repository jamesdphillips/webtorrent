set -eu
cd "$(dirname "$0")/.."
original=$PWD
profile_tests=$original/test/profiles
profiles_root=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-profiles.XXXXXXXX")
profile_clean() {
 status=$?
 if [ "$status" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$profiles_root"
 else printf 'Profile test files: %s\n' "$profiles_root" >&2;fi
}
trap profile_clean 0
trap 'exit 143' INT HUP TERM
publisher=$profiles_root/publisher\ project
artifacts=$profiles_root/artifacts
mkdir "$publisher" "$artifacts" "$profiles_root/consumers" "$profiles_root/shims" "$profiles_root/tmp"
for name in lib src script bin data;do cp -R "$original/$name" "$publisher/$name";done
ln -s "$original/../shcc-cli" "$profiles_root/shcc-cli"
TMPDIR=$profiles_root/tmp;export TMPDIR
XDG_CACHE_HOME=$profiles_root/publisher-cache;export XDG_CACHE_HOME
printf hi >"$profiles_root/payload"
{
 printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
 openssl dgst -sha1 -binary "$profiles_root/payload"
 printf ee
} >"$profiles_root/file.torrent"
cat >"$profiles_root/shims/xcrun" <<'SHIM'
#!/bin/sh
printf called >>"$PROFILE_SDK_CALLS"
exit 97
SHIM
chmod +x "$profiles_root/shims/xcrun"
original_path=$PATH
. "$profile_tests/common.sh"
. "$profile_tests/consumer.sh"
. "$profile_tests/package.sh"
. "$profile_tests/wss.sh"
rm "$profiles_root/shims/xcrun"
. "$profile_tests/config.sh"
. "$profile_tests/quota.sh"
. "$profile_tests/publication.sh"
printf 'PASS: profile artifacts, relocated consumers, dependencies, quotas and atomic publication\n'
