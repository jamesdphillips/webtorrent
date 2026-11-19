mkdir -p "$app_root/seed/bundle" "$app_root/output" "$app_root/receive" "$app_root/temp"
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' > "$app_root/payload"
dd if="$app_root/payload" bs=1 count=27000 of="$app_root/seed/bundle/a" 2>/dev/null
dd if="$app_root/payload" bs=1 skip=27000 of="$app_root/seed/bundle/b" 2>/dev/null
{
    printf 'd5:filesld6:lengthi27000e4:pathl1:aeed6:lengthi13000e4:pathl1:beee4:name6:bundle7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi32768e6:pieces40:'
    dd if="$app_root/payload" bs=32768 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$app_root/payload" bs=32768 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$app_root/info"
hash=$(openssl dgst -sha1 "$app_root/info");hash=${hash##* }
{ printf d4:info;cat "$app_root/info";printf e; } > "$app_root/file.torrent"
url=http://127.0.0.1:$tracker_port/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$app_root/info";printf e; } > "$app_root/reverse.torrent"
{
    printf 'd8:intervali10e5:peers6:'
    awk -v host="$interop_host" -v port="$seed_port" 'BEGIN{split(host,a,".");printf "%c%c%c%c%c%c",a[1],a[2],a[3],a[4],int(port/256),port%256}'
    printf e
} > "$app_root/tracker"
