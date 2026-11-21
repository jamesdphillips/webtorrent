. "$ICE_ROOT/channel-worker.sh"
. "$ICE_ROOT/channel-crypto.sh"
channel_open() {
    openssl rand 8 > "$root/channel.seed" || return 1
    od -An -v -tu1 "$root/channel.seed" | awk '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END{
            if(n!=8)exit 1
            for(i=1;i<=4;i++){tag=tag*256+b[i];tsn=tsn*256+b[i+4]}
            if(!tag)exit 1
            printf "%.0f %.0f\n",tag,tsn
        }
    ' > "$root/channel.ids" || return 1
    read -r channel_tag channel_first < "$root/channel.ids" || return 1
    (umask 077;openssl rand -hex 32 > "$root/channel.key") || return 1
    read -r channel_key < "$root/channel.key" || return 1
    channel_worker_open || return 1
    channel_offset=0
    channel_event init "$(transport_now "$udp_binary")"
}
channel_tick() {
    channel_batch=0
    while [ "$channel_batch" -lt 8 ];do
        channel_total=$(wc -c < "$root/app.out")
        [ "$((channel_total-channel_offset))" -ge 4 ] || break
        dd if="$root/app.out" bs=1 skip="$channel_offset" count=4 2>/dev/null |
            od -An -v -tu1 > "$root/channel.header"
        channel_size=$(awk 'BEGIN{p=1}{for(i=1;i<=NF;i++){n+=$i*p;p*=256}}END{print n+0}' "$root/channel.header")
        [ "$channel_size" -ge 16 ] && [ "$channel_size" -le 65535 ]
        [ "$((channel_total-channel_offset))" -ge "$((channel_size+4))" ] || break
        dd if="$root/app.out" bs=1 skip="$((channel_offset+4))" count="$channel_size" 2>/dev/null |
            od -An -v -tx1 | tr -d ' \n' > "$root/channel.packet"
        channel_hex=$(cat "$root/channel.packet")
        channel_event packet "$(transport_now "$udp_binary")" "$channel_hex"
        channel_offset=$((channel_offset+channel_size+4));channel_batch=$((channel_batch+1))
    done
    channel_event tick "$(transport_now "$udp_binary")"
}
