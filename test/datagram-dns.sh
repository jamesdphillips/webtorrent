set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dns-test.XXXXXXXX")
trap 'rm -rf "$work"' 0
bin/webtorrent-build-datagram "$work/udp"
for host in 127.0.0.1 ::1; do
    "$work/udp" resolve "$host" 6881 > "$work/first"
    "$work/udp" resolve "$host" 6881 all > "$work/all"
    [ "$(wc -c < "$work/first")" -eq 28 ]
    cmp "$work/first" "$work/all"
done
"$work/udp" resolve localhost 6881 > "$work/first"
[ "$(wc -c < "$work/first")" -eq 28 ]
"$work/udp" resolve localhost 6881 all > "$work/all"
od -An -v -tu1 "$work/all" > "$work/bytes"
awk '
    {for(i=1;i<=NF;i++)b[++n]=$i}
    END {
        if(n<56 || n%28)exit 1
        for(at=0;at<n;at+=28){
            f=b[at+2];if(f!=2 && f!=30)exit 1
            if(b[at+1]!=(f==2?16:28) || b[at+3]!=26 || b[at+4]!=225)exit 1
            families[f]++
        }
        if(!families[2] || !families[30])exit 1
    }' "$work/bytes"
# The one-result API remains a member of the complete result set.
od -An -v -tu1 "$work/first" > "$work/first-bytes"
awk '
    NR==FNR{for(i=1;i<=NF;i++)first[++n]=$i;next}
    {for(i=1;i<=NF;i++)all[++m]=$i}
    END{
        for(at=0;at<m;at+=28){same=1;for(i=1;i<=28;i++)if(first[i]!=all[at+i])same=0;if(same)found=1}
        exit !found
    }' "$work/first-bytes" "$work/bytes"
if "$work/udp" resolve localhost 6881 wrong > "$work/out"; then exit 1; fi
[ ! -s "$work/out" ]
printf 'PASS: DNS first/all results, IPv4/IPv6 records, ports, and invalid mode\n'
