consent_delay() {
    while :;do
        value=$(od -An -N2 -tu2 /dev/urandom | awk 'NF{print $1;exit}') || return 1
        [ "$value" -ge 64032 ] || break
    done
    printf '%s\n' "$((4000+value%2001))"
}
consent_apply() {
    [ "$event" = CONSENT ] || return 1
    if [ "$token" != active ];then
        if [ -n "${consent_slot-}" ];then
            printf '0\n' > "$consent_slot/consent-next" && mv "$consent_slot/consent-next" "$consent_slot/consent-until" || return 1
        fi
        printf '%s\n' "$token" > "$root/consent-ended" || return 1
        return 2
    fi
    read -r consent_expires consent_base consent_peer consent_due consent_extra <<EOF_VALUE
$payload
EOF_VALUE
    consent_id=$(awk -v address="$consent_base" '$2==address{print $1;exit}' "$root/bases") || return 1
    [ -n "$consent_id" ] || return 1
    consent_slot=$root/base$consent_id
    : > "$consent_slot/consent-required" || return 1
    ice_route "$consent_peer" "$root/consent.to" || return 1
    cp "$root/consent.to" "$consent_slot/peer-next" && mv "$consent_slot/peer-next" "$consent_slot/consent-peer" || return 1
    printf '%s\n' "$consent_expires" > "$consent_slot/consent-next" && mv "$consent_slot/consent-next" "$consent_slot/consent-until" || return 1
    printf '%s %s %s\n' "$consent_expires" "$consent_base" "$consent_peer" > "$root/consent-path" || return 1
}
consent_open() {
    ice_event consent-start "$(transport_now "$udp_binary")" "$(consent_delay)" || return 1
    consent_apply || return $?
    consent_password=$password
    : > "$root/consent-started"
}
consent_tick() {
    consent_now=$(transport_now "$udp_binary") || return 1
    if [ "$consent_now" -ge "$consent_expires" ];then
        ice_event consent-state "$consent_now" || return 1
        consent_apply || return $?
    fi
    [ "$consent_now" -ge "$consent_due" ] || return 0
    ice_event consent-send "$consent_now" "$(openssl rand -hex 12)" "$(consent_delay)" || return 1
    if [ "$event" = CONSENT ] && [ "$token" = SEND ];then
        ice_write_hex "$payload" > "$root/consent.unsigned" || return 1
        ice_seal "${consent_password-$password}" < "$root/consent.unsigned" > "$root/consent.packet" || return 1
        ice_base_send "$consent_base" "$root/consent.to" "$root/consent.packet" || return 1
        printf '%s %s\n' "$consent_now" "$(ice_hex_file "$root/consent.packet" | cut -c17-40)" >> "$root/consent-sent"
        ice_event consent-state "$(transport_now "$udp_binary")" || return 1
        consent_apply || return $?
    elif [ "$event" != WAIT ];then consent_apply || return $?;fi
}
browser_consent_result() {
    [ "$1" -ne 0 ] || return 0
    if [ "$1" -eq 2 ] && { [ -f "$root/channel.shutdown" ] ||
        { [ "${restart_previous-no}" = yes ] && [ "${restart_state-idle}" != idle ]; }; };then
        : >"$root/restart-data-paused";return
    fi
    return 1
}
