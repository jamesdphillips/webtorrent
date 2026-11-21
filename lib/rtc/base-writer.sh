base_writer() {
    exec 8<&-
    exec 7>"$udp_dir/in"
    . "$ICE_ROOT/srflx-keepalive.sh"
    sender= sleeper=
    trap 'stop_children "$sender" "$sleeper"' 0
    trap 'exit 143' INT HUP TERM
    out=0
    while [ ! -f "$base/stop" ];do
        srflx_keepalive || exit 1
        batch=0
        while [ "$batch" -lt 8 ] && [ -f "$base/out/$out" ];do
            mv "$base/out/$out" "$base/sending"
            size=$(wc -c < "$base/sending")
            [ "$size" -ge 28 ] && [ "$size" -le 65563 ]
            if ! base_permitted;then out=$(((out+1)%32));batch=$((batch+1));continue;fi
            awk -v n="$size" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}' > "$base/header"
            cat "$base/header" "$base/sending" >&7 & sender=$!
            printf '%s\n' "$sender" > "$base/sender"
            wait "$sender";sender=
            if [ -f "$base/../../capture" ];then base_trace out "$base/sending" "$(transport_now "$udp_binary")";fi
            rm -f "$base/sender"
            out=$(((out+1)%32));batch=$((batch+1))
        done
        # Only this actor writes native commands. The reader accepts fixed tag 1.
        udp_generation=0;udp_timeout 25
        sleep .025 & sleeper=$!;wait "$sleeper";sleeper=
    done
}
