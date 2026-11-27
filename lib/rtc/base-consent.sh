base_deadline() {
    consent_until=
    read -r consent_until < "$base/consent-until" || return 1
    case $consent_until in ''|*[!0-9]*|?????????????????*) return 1 ;; esac
    [ "$consent_until" -le 9007199254740991 ]
}
base_permitted() {
    [ -f "$base/consent-required" ] || return 0
    od -An -j28 -N20 -v -tu1 "$base/sending" > "$base/kind" || return 1
    if awk -v size="$size" '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END{kind=b[1]*256+b[2];len=b[3]*256+b[4];exit !(n==20&&(kind==1||kind==257||kind==273)&&b[5]==33&&b[6]==18&&b[7]==164&&b[8]==66&&len%4==0&&len==size-48)}
    ' "$base/kind";then return 0;fi
    base_deadline || return 1
    [ "$(transport_now "$udp_binary")" -lt "$consent_until" ] || return 1
    dd if="$base/sending" bs=28 count=1 2>/dev/null > "$base/target" || return 1
    udp_same_peer "$base/target" "$base/consent-peer"
}
base_native_guard() {
    trap - 0
    exec 8<&-
    consent_owner=$1;guard_sleep=;consent_lost=no
    trap 'stop_children "$guard_sleep"' 0
    trap 'exit 143' INT HUP TERM
    while kill -0 "$consent_owner" 2>/dev/null;do
        guard_delay=.25
        if [ -f "$base/consent-until" ];then
            guard_delay=.025
            if ! base_deadline || ! guard_now=$(transport_now "$udp_binary") || [ "$guard_now" -ge "$consent_until" ];then consent_lost=yes;break;fi
        fi
        sleep "$guard_delay" & guard_sleep=$!
        wait "$guard_sleep" || exit
        guard_sleep=
    done
    [ "$consent_lost" != yes ] || : > "$base/consent-stopped"
    kill -KILL "$udp_pid" 2>/dev/null || :
    [ "$consent_lost" != yes ] || kill -TERM "$consent_owner" 2>/dev/null || :
    stop_children "$writer" "$guard" "$writer_guard"
}
