srflx_record() {
    read -r gather_kind mapped_endpoint mapped_host mapped_port <"$base/gather-result" || return 1
    [ "$gather_kind" = MAPPED ] || return 0
    read -r base_endpoint <"$base/endpoint" || return 1
    # Cross-family mappings need an address translator; no such route exists here.
    [ "${mapped_endpoint%%:*}" = "${base_endpoint%%:*}" ] || return 0
    [ "$mapped_endpoint" != "$base_endpoint" ] || return 0
    gather_foundation=$(printf '%s %s\n' "$host" "$gather_endpoint" | shasum -a 256 | cut -c1-24) || return 1
    gather_priority=$((100*16777216+preference*256+255))
    printf '%s %s %s S%s srflx\n' "$mapped_endpoint" "$base_endpoint" "$gather_priority" "$gather_foundation" >"$base/srflx.plan" || return 1
    read -r ignored ignored ignored ignored related_host related_port ignored <"$base/host/candidate" || return 1
    printf 'candidate:S%s 1 udp %s %s %s typ srflx raddr %s rport %s\n' \
        "$gather_foundation" "$gather_priority" "$mapped_host" "$mapped_port" "$related_host" "$related_port" >"$base/srflx.candidate"
}
