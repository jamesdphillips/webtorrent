# A resumed HTTP file ends inside a torrent piece spanning another file.
rm -rf "$work/state" "$work/out"
mkdir "$work/files"
dd if="$work/payload" bs=1 count=12345 of="$work/files/a" 2>/dev/null
dd if="$work/payload" bs=1 skip=12345 of="$work/files/b" 2>/dev/null
{
    printf 'd5:filesld6:lengthi12345e4:pathl1:aeed6:lengthi27655e4:pathl1:beee4:name6:bundle12:piece lengthi20000e6:pieces40:'
    dd if="$work/payload" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
url=http://127.0.0.1:$port/
{ printf d4:info; cat "$work/info"; printf '8:url-list%s:%se' "${#url}" "$url"; } > "$work/file.torrent"
start partial "$work/files"
if run; then exit 1; fi
stop
start range "$work/files"
run
cat "$work/out/bundle/a" "$work/out/bundle/b" > "$work/result"
cmp "$work/payload" "$work/result"
stop
rm -rf "$work/out"
run
cat "$work/out/bundle/a" "$work/out/bundle/b" > "$work/result"
cmp "$work/payload" "$work/result"
