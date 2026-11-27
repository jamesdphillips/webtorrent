channel_stream_input() {
    exec 1>&- 9>&-
    stream_job=
    trap 'stream_result=$?;stop_children "$stream_job";printf "%s\n" "$stream_result" >"$root/stream-input.status"' 0
    trap 'exit 143' INT HUP TERM
    while :;do
        dd bs="$stream_limit" count=1 <&6 > "$stream/input-next" 2>/dev/null & stream_job=$!
        printf '%s\n' "$stream_job" > "$stream/input-pid"
        wait "$stream_job" || exit 1;stream_job=
        rm "$stream/input-pid"
        if [ ! -s "$stream/input-next" ];then : > "$stream/input-eof";return;fi
        mv "$stream/input-next" "$stream/input"
        IFS= read -r credit <&5
    done
}
channel_stream_output() {
    exec 0<&- 5>&- 6<&-
    stream_job=
    trap 'stream_result=$?;stop_children "$stream_job";printf "%s\n" "$stream_result" >"$root/stream-output.status"' 0
    trap 'exit 143' INT HUP TERM
    while :;do
        IFS= read -r delivery <&9
        read -r serial < "$stream/delivery.serial"
        cat "$stream/delivery" & stream_job=$!
        printf '%s\n' "$stream_job" > "$stream/output-pid"
        wait "$stream_job" || exit 1;stream_job=
        rm "$stream/output-pid"
        printf '%s\n' "$serial" > "$stream/ack-next"
        mv "$stream/ack-next" "$stream/ack"
    done
}
channel_stream_command() {
    printf '%s %s %s %s\n' "$1" "$2" "${3-}" "${4-}" > "$root/commands/.next"
    mv "$root/commands/.next" "$root/commands/$request"
    tries=0
    until [ -f "$root/responses/$request" ];do
        kill -0 "$broker" 2>/dev/null || return 1
        tries=$((tries+1));[ "$tries" -lt 2000 ] || return 1;sleep .01
    done
    read -r result < "$root/responses/$request"
    rm "$root/responses/$request"
    request=$((request+1))
    case $result in ACCEPTED) return 0 ;; REJECTED) return 2 ;; *) return 1 ;; esac
}
channel_stream_release() {
    slot=$(((serial-1)%64))
    rm "$root/messages/$slot.ready" "$root/messages/$slot.meta"
    channel_stream_command consume "$serial"
    serial=$((serial+1))
}
channel_stream_deliver() {
    if [ -f "$stream/delivery" ];then
        [ -f "$stream/ack" ] || return 0
        read -r received < "$stream/ack";[ "$received" -eq "$serial" ] || return 1
        rm "$stream/delivery" "$stream/delivery.serial" "$stream/ack"
        channel_stream_release || return 1
    fi
    slot=$(((serial-1)%64))
    [ -s "$root/messages/$slot.ready" ] || return 0
    read -r ready < "$root/messages/$slot.ready" || return 0
    [ "$ready" -eq "$serial" ] || return 1
    read -r received type incoming ppid size label protocol < "$root/messages/$slot.meta"
    [ "$received" -eq "$serial" ] && [ "$incoming" -eq "$sid" ] || return 1
    if [ "$type" = OPEN ];then
        [ "$ppid" -eq 50 ] && [ "$size" -eq 0 ] && [ ! -f "$stream/open" ] || return 1
        [ "$(sed -n '2p' "$root/messages/$slot.meta")" = 'mode 0 0' ] || return 1
        : > "$stream/open";rm "$root/messages/$slot.data"
        channel_stream_release
    elif [ "$type" = CLOSE ];then
        [ "$ppid" -eq 0 ] && [ "$size" -eq 0 ] && [ -f "$stream/open" ] && [ ! -f "$stream/channel-closed" ] || return 1
        rm "$root/messages/$slot.data"
        channel_stream_release || return 1
        : >"$stream/channel-closed";: >"$stream/shutdown"
    else
        [ "$type" = MESSAGE ] && [ "$ppid" -eq 53 ] && [ -f "$stream/open" ] || return 1
        [ "$(wc -c < "$root/messages/$slot.data")" -eq "$size" ] || return 1
        mv "$root/messages/$slot.data" "$stream/delivery"
        printf '%s\n' "$serial" > "$stream/delivery.serial"
        printf '\n' >&9
    fi
}
