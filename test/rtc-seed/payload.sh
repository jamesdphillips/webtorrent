awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$base/payload"
cp "$base/payload" "$base/seed/tiny"
{
 printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
 dd if="$base/payload" bs=20000 count=1 2>/dev/null|openssl dgst -sha1 -binary
 dd if="$base/payload" bs=20000 skip=1 count=1 2>/dev/null|openssl dgst -sha1 -binary
 printf e
} >"$base/info"
url=ws://127.0.0.1:$port/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$base/info";printf e; } >"$base/file.torrent"
