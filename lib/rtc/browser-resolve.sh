browser_resolve_plan() {
    : >"$root/resolved.next" || return 1
    while read -r foundation priority host port type;do
        "$udp_binary" resolve "$host" "$port" all >"$root/addresses" &resolver=$!
        code=0;wait "$resolver" || code=$?;resolver=
        [ "$code" -eq 0 ] || continue
        records=$(($(wc -c <"$root/addresses")/28));index=0
        while [ "$index" -lt "$records" ];do
            endpoint=$(dd if="$root/addresses" bs=28 skip="$index" count=1 2>/dev/null | od -An -v -tu1 | awk -f "$ICE_ROOT/endpoint.awk") || return 1
            printf '%s %s %s %s\n' "$foundation" "$priority" "$endpoint" "$type" >>"$root/resolved.next" || return 1
            index=$((index+1))
        done
    done <"$root/remote-plan"
    mv "$root/resolved.next" "$root/resolved" && : >"$root/remote-ready"
}
