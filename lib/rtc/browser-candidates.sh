browser_candidates_local() {
    while read -r id endpoint priority foundation;do
        type=$(awk '{print $8}' "$root/base$id/host/candidate") || return 1
        ice_event local 1 1 "$endpoint" "$endpoint" "$priority" "$foundation" "$type" || return 1
        [ "$event" = CANDIDATE ] || return 1
        if [ -s "$root/base$id/srflx.plan" ];then
            read -r address base_endpoint srflx_priority srflx_foundation type <"$root/base$id/srflx.plan" || return 1
            ice_event local 1 1 "$address" "$base_endpoint" "$srflx_priority" "$srflx_foundation" "$type" || return 1
            [ "$event" = CANDIDATE ] || return 1
        fi
    done <"$1"
}
browser_candidates_resolved() {
    while read -r foundation priority endpoint type;do
        ice_event remote 1 1 "$endpoint" "$endpoint" "$priority" "$foundation" "$type" || return 1
        [ "$event" = CANDIDATE ] || return 1
    done <"$1"
}
browser_candidates_start() {
    ice_event start 100 || return 1
    if [ "$event" != FORMED ];then
        ice_event await 100 || return 1
        [ "$event" = WAITING ] || return 1
        : >"$root/awaiting-remote"
    fi
}
