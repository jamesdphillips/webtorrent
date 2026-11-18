seed_metadata() {
    event=$(metadata_event) || return 1
    set -- $event
    case $1 in
        hello) remote_id=$2 ;;
        request)
            [ "$remote_id" -ne 0 ] || return 1
            part=$2; local_size=$(wc -c < "$work/info")
            if [ "$part" -ge "$(((local_size+16383)/16384))" ]; then
                printf 'd8:msg_typei2e5:piecei%see' "$part" > "$work/extension"
            else
                printf 'd8:msg_typei1e5:piecei%se10:total_sizei%see' "$part" "$(printf %s "$local_size" | tr -d ' ')" > "$work/extension"
                dd if="$work/info" bs=16384 skip="$part" count=1 2>/dev/null >> "$work/extension" || return 1
            fi
            peer_extended "$remote_id" "$work/extension" ;;
    esac
}
