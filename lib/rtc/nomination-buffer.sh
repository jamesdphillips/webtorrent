nomination_buffer_open() {
    nomination_window=${BROWSER_NOMINATION_WINDOW_MS-0}
    case $nomination_window in ''|*[!0-9]*|??????*) return 1 ;; esac
    case $nomination_window in 0|[1-9]*) ;; *) return 1 ;; esac
    [ "$nomination_window" -le 5000 ] || return 1
    nomination_done=no;nomination_serial=0;nomination_due=0
    mkdir "$root/nominations"
    : > "$root/nominations/index"
}
# 0 queued, 1 ordinary, 2 I/O or configured capacity failure.
nomination_stage() {
    [ "$nomination_window" -gt 0 ] && [ "$nomination_done" = no ] && [ "${ICE_NOMINATION_POLICY-all}" = single ] || return 1
    od -An -v -tu1 "$root/accepted" > "$root/nomination.bytes" || return 2
    ice_check_awk -v local_ufrag="$own_ufrag" -v remote_ufrag="$remote_ufrag" \
        -f "$ICE_ROOT/nomination-fields.awk" "$root/nomination.bytes" > "$root/nomination.priority" || return 2
    read -r nomination_priority < "$root/nomination.priority" || return 1
    nomination_entry=$(awk -v source="$1" -v base="$2" '$4==base&&$5==source{print $3;exit}' "$root/nominations/index") || return 2
    if [ -z "$nomination_entry" ];then
        [ "$nomination_serial" -lt 64 ] || return 2
        nomination_serial=$((nomination_serial+1));nomination_entry=$nomination_serial
        nomination_local=$(awk -v base="$2" '$2==base{print $3;exit}' "$root/bases") || return 2
        [ -n "$nomination_local" ] || return 2
        awk -v g="$nomination_priority" -v d="$nomination_local" -v id="$nomination_entry" -v base="$2" -v source="$1" \
            'BEGIN{printf "%.0f %.0f %d %s %s\n",(g<d?g:d),2*(g>d?g:d)+(g>d),id,base,source}' >> "$root/nominations/index" || return 2
    fi
    printf '%s %s %s\n' "$1" "$2" "$(ice_hex_file "$root/accepted")" > "$root/nominations/$nomination_entry" || return 2
    cp "$udp_dir/from" "$root/nominations/$nomination_entry.from" || return 2
    if [ "$nomination_due" -eq 0 ];then nomination_due=$(($(transport_now "$udp_binary")+nomination_window));fi
}
nomination_flush() {
    [ "$nomination_done" = no ] && [ "$nomination_due" -gt 0 ] || return 0
    [ "$(transport_now "$udp_binary")" -ge "$nomination_due" ] || return 0
    nomination_done=yes
    LC_ALL=C sort -k1,1nr -k2,2nr -k3,3n "$root/nominations/index" > "$root/nomination.order" || return 1
    while read -r held_hi held_lo held_id held_base held_source;do
        read -r held_source held_base held_hex < "$root/nominations/$held_id" || return 1
        ice_event request "$(transport_now "$udp_binary")" "$held_source" "$held_base" "$held_hex" "$(openssl rand -hex 8)" || return 1
        printf '%s %s\n' "$event" "$token" >> "$root/transcript"
        if [ "$event" = REPLY ];then
            ice_write_hex "$payload" > "$root/unsigned-reply" || return 1
            ice_seal "$own_password" < "$root/unsigned-reply" > "$root/response" || return 1
            ice_base_send "$held_base" "$root/nominations/$held_id.from" "$root/response" || return 1
        fi
    done < "$root/nomination.order"
}
