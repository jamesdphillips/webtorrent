awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$seed_root/payload"
{
    printf 'd6:lengthi40000e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi32768e6:pieces40:'
    for piece in 0 1;do dd if="$seed_root/payload" bs=32768 skip="$piece" count=1 2>/dev/null | openssl dgst -sha1 -binary;done
    printf '7:privatei1ee'
} >"$seed_root/info"
openssl dgst -sha1 -binary "$seed_root/info" >"$seed_root/info-sha"
for piece in 0 1;do dd if="$seed_root/payload" bs=32768 skip="$piece" count=1 2>/dev/null | openssl dgst -sha1 | sed 's/.*= //';done >"$seed_root/hashes"
