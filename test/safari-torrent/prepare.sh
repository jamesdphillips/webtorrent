# Prepare source-pinned local browser/CLI fixtures; no native or RTC starts.
set -eu
LC_ALL=C;export LC_ALL
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)||exit 1
[ "$#" -ge 1 ]&&[ "$#" -le 2 ]||exit 2
project=$1
fixtures=${SAFARI_TEST_PROJECT-$project}
snapshot=${SAFARI_SNAPSHOT_ROOT-$here/../safari-current}
umask 077
if [ "$#" = 2 ];then mkdir "$2";out=$(CDPATH= cd -P -- "$2"&&pwd)
else out=$(mktemp -d /private/tmp/webtorrent-safari-torrent.XXXXXXXX);fi
. "$snapshot/pins.sh"
. "$snapshot/snapshot.sh"
snapshot_init "$project" "$out"
cp "$snapshot/pins.sh" "$out/pins.sh"
cp "$here/diagnostic-snapshot.sh" "$out/diagnostic-snapshot.sh"
for name in client codec seed data page;do
 suffix=js;[ "$name" != page ]||suffix=html
 dash "$here/$name.sh" >"$out/$name.$suffix"
done
for name in run-case observe tracker-listener tracker-handler;do
 { printf '#!/bin/sh\n';cat "$here/$name.sh"; } >"$out/$name"
 chmod 755 "$out/$name"
done
{ printf '#!/bin/sh\n';cat "$snapshot/verify-source.sh"; } >"$out/verify-source"
chmod 755 "$out/verify-source"
cp "$fixtures/test/listen-port.sh" "$out/listen-port.sh"
for name in server-io.sh tracker-frame.awk relay-send.awk;do cp "$fixtures/test/rtc-ws/$name" "$out/$name";done
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$out/payload.bin"
{
 printf 'd6:lengthi40000e4:name4:tiny7:padding20000:'
 awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",(i*7)%256}'
 printf '12:piece lengthi32768e6:pieces40:'
 for piece in 0 1;do dd if="$out/payload.bin" bs=32768 skip="$piece" count=1 2>/dev/null|openssl dgst -sha1 -binary;done
 printf '7:privatei1ee'
} >"$out/info.bin"
openssl dgst -sha1 "$out/info.bin"|sed 's/.*= //' >"$out/info.sha1"
printf '%s' '-SF0001-123456789012' >"$out/seed-peer-id"
[ "$(wc -c <"$out/seed-peer-id")" -eq 20 ]
for name in v4-dash v6-system;do mkdir "$out/$name";done
: >"$out/prepared-ready"
snapshot_seal "$out" >"$out/results.preparation"
printf '%s\n' "$out"
