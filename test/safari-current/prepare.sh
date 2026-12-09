# Offline only: copy and pin inputs; no browser, native helper or socket starts.
set -eu
LC_ALL=C;export LC_ALL
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)||exit 1
[ "$#" -ge 1 ]&&[ "$#" -le 2 ]||exit 2
project=$1
umask 077
if [ "$#" = 2 ];then mkdir "$2";out=$(CDPATH= cd -P -- "$2"&&pwd)
else out=$(mktemp -d /private/tmp/webtorrent-safari-current.XXXXXXXX);fi
. "$here/pins.sh"
. "$here/snapshot.sh"
snapshot_init "$project" "$out"
cp "$here/pins.sh" "$out/pins.sh"
for name in client page;do
 suffix=js;[ "$name" != page ]||suffix=html
 dash "$here/$name.sh" >"$out/$name.$suffix"
done
for name in verify-source run-case command notice;do
 { printf '#!/bin/sh\n';cat "$here/$name.sh"; } >"$out/$name"
 chmod 755 "$out/$name"
done
for name in v4-dash v6-system;do
 mkdir "$out/$name"
 printf '0\n' >"$out/$name/request";printf '1\n' >"$out/$name/notice"
 for generation in 1 2;do
  awk -v g="$generation" 'BEGIN{for(i=0;i<16384;i++)printf "%c",(i+g*17)%256}' >"$out/$name/browser-$generation.bin"
  awk -v g="$generation" 'BEGIN{for(i=0;i<16384;i++)printf "%c",((255-i+g*31)%256+256)%256}' >"$out/$name/native-$generation.bin"
  od -An -v -tx1 "$out/$name/native-$generation.bin"|tr -d ' \n' >"$out/$name/native-$generation.hex"
  printf '\n' >>"$out/$name/native-$generation.hex"
 done
done
: >"$out/prepared-ready"
snapshot_seal "$out" >"$out/results.preparation"
printf '%s\n' "$out"
