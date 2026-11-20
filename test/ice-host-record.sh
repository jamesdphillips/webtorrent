set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-host-record.XXXXXXXX")
trap 'rm -rf "$work"' 0
decode() {
    awk -v foundation=h1 -v component=1 -v preference=65535 -v endpoint="$work/endpoint" \
        -f lib/ice/address.awk -f lib/ice/host-record.awk
}
record() {
    awk -v mode="$1" 'BEGIN{
        b[1]=b[29]=16;b[2]=b[30]=2;b[5]=b[33]=192;b[7]=b[35]=2;b[8]=b[36]=1
        b[31]=9;b[32]=196;n=56
        if(mode~/^v6/){
            for(i=1;i<=56;i++)b[i]=0
            b[1]=b[29]=28;b[2]=b[30]=30
            b[9]=b[37]=254;b[10]=b[38]=128;b[24]=b[52]=1;b[25]=b[53]=7
            b[31]=9;b[32]=196
        }
        if(mode=="mismatch")b[36]=2
        if(mode=="family")b[30]=30
        if(mode=="length")b[29]=28
        if(mode=="port")b[31]=b[32]=0
        if(mode=="short")n=55
        if(mode=="extra")n=57
        if(mode=="byte")b[56]=256
        if(mode=="loopback")b[5]=b[33]=127
        if(mode=="v6scope")b[53]=8
        if(mode=="v6unscoped")b[25]=b[53]=0
        for(i=1;i<=n;i++)printf "%d ",b[i];print ""
    }'
}
record v4 | decode > "$work/candidate"
printf 'candidate:h1 1 udp 2130706431 192.0.2.1 2500 typ host\n' > "$work/want"
cmp "$work/candidate" "$work/want"
printf '4:c0000201:2500:0\n' > "$work/want";cmp "$work/endpoint" "$work/want"
record v6 | decode > "$work/candidate"
printf 'candidate:h1 1 udp 2130706431 fe80:0000:0000:0000:0000:0000:0000:0001 2500 typ host\n' > "$work/want"
cmp "$work/candidate" "$work/want"
printf '6:fe800000000000000000000000000001:2500:7\n' > "$work/want";cmp "$work/endpoint" "$work/want"
for mode in mismatch family length port short extra byte loopback v6scope v6unscoped;do
    rm -f "$work/endpoint"
    record "$mode" > "$work/input"
    if decode < "$work/input" > "$work/out";then exit 1;fi
    [ ! -s "$work/out" ];[ ! -e "$work/endpoint" ]
done
printf 'PASS: candidate/endpoint encoding, scoped IPv6, exact address identity, port and malformed record rejection\n'
