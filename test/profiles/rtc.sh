# Only the local gather function is replaced; all production code comes from the archive.
set -eu
[ "$#" = 2 ]||{ printf 'Usage: test/profiles/rtc.sh FULL_ARCHIVE FIXTURE_PROJECT\n' >&2;exit 2; }
archive=$1;fixtures=$2
case $archive in /*);;*)archive=$PWD/$archive;;esac
case $fixtures in /*);;*)fixtures=$PWD/$fixtures;;esac
helper_dir=$(CDPATH= cd "$(dirname "$0")"&&pwd)
. "$helper_dir/rtc-files.sh"
stage=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-package-rtc.XXXXXXXX")
check=;folder=
trap profile_rtc_clean 0
trap 'exit 143' HUP INT TERM
profile_rtc_manifest "$fixtures" >"$stage/fixtures-before.sha256"
shasum -a 256 "$helper_dir/rtc.sh" "$helper_dir/rtc-files.sh" >"$stage/helper.sha256"
mkdir "$stage/shims"
cat >"$stage/shims/xcrun" <<'SHIM'
#!/bin/sh
printf 'called\n' >>"$PACKAGE_RTC_SDK_CALLS"
exit 97
SHIM
chmod +x "$stage/shims/xcrun"
PATH=$stage/shims:$PATH;export PATH
PACKAGE_RTC_SDK_CALLS=$stage/sdk-calls;export PACKAGE_RTC_SDK_CALLS
unset CHANNEL_STREAM_RESET CHANNEL_INTERLEAVING CHANNEL_LOCAL_PORT CHANNEL_PEER_PORT BROWSER_DTLS_BINARY
shasum -a 256 "$archive" >"$stage/archive.sha256"
for runner in dash /bin/sh;do
 tag=dash;[ "$runner" != /bin/sh ]||tag=system
 folder=$stage/$tag;consumer=$folder/consumer\ space
 mkdir -p "$consumer"
 tar -xf "$archive" -C "$consumer"
 [ ! -e "$folder/shcc-cli" ]
 [ "$(find "$consumer/bin" -type f|wc -l)" -eq 1 ]
 [ "$(find "$consumer/script" -type f|wc -l)" -eq 3 ]
 for binding in info seed download;do [ -f "$consumer/script/$binding-webtorrent" ];done
 [ ! -e "$consumer/lib/profile" ]&&[ ! -e "$consumer/script/package-profile" ]
 [ -f "$consumer/data/native/datagram" ]&&[ -f "$consumer/data/native/transport" ]
 # Attach test-only files. No publisher source, production binding or library is copied.
 mkdir "$consumer/test" "$consumer/test/rtc-ws"
 cp -R "$fixtures/test/rtc-seed" "$consumer/test/rtc-seed"
 for file in listen-port.sh rtc-loopback-local.sh rtc-failure-snapshot.sh;do
  cp "$fixtures/test/$file" "$consumer/test/$file"
 done
 for file in server-io.sh tracker-frame.awk relay-send.awk;do
  cp "$fixtures/test/rtc-ws/$file" "$consumer/test/rtc-ws/$file"
 done
 profile_rtc_manifest "$consumer" >"$folder/inputs-before.sha256"
 XDG_CACHE_HOME=$folder/empty-cache;export XDG_CACHE_HOME
 RTC_PROJECT=$consumer RTC_SEED_TEST_DIR=$consumer/test/rtc-seed RTC_SEED_TEST_SHELL=$runner RTC_SEED_CLIENTS=2 KEEP_WORK=yes \
  "$runner" "$consumer/test/rtc-seed/check.sh" >"$folder/run.log" 2>&1 &check=$!
 result=0;wait "$check"||result=$?;check=
 record=0;profile_rtc_record "$folder"||record=$?
 [ "$result" = 0 ]||exit "$result"
 [ "$record" = 0 ]||exit 1
 [ ! -e "$PACKAGE_RTC_SDK_CALLS" ]&&[ ! -e "$XDG_CACHE_HOME" ]
 profile_rtc_manifest "$consumer" >"$folder/inputs-after.sha256"
 cmp "$folder/inputs-before.sha256" "$folder/inputs-after.sha256"
 read -r root <"$folder/fixture-root"
 [ -n "$root" ]&&[ -d "$root" ]
 cmp "$root/payload" "$root/out1/tiny";cmp "$root/payload" "$root/out2/tiny"
 [ "$(wc -c <"$root/payload")" -eq 40000 ]
 [ "$(cat "$root/seed-uploaded")" = 80000 ]
 [ -s "$root/concurrent-workers" ]&&[ -f "$root/tracker/complete" ]
 printf 'PASS: packaged %s concurrent WebRTC seed/download, 2x40000 bytes, 80000 uploaded, archive runtime only; no compiler/SDK/cache or extra bindings\n' "$tag"
done
shasum -a 256 "$archive" >"$stage/archive-after.sha256"
cmp "$stage/archive.sha256" "$stage/archive-after.sha256"
profile_rtc_manifest "$fixtures" >"$stage/fixtures-after.sha256"
cmp "$stage/fixtures-before.sha256" "$stage/fixtures-after.sha256"
shasum -a 256 "$helper_dir/rtc.sh" "$helper_dir/rtc-files.sh" >"$stage/helper-after.sha256"
cmp "$stage/helper.sha256" "$stage/helper-after.sha256"
printf 'PASS: packaged full-profile WebRTC transfer checks\n'
