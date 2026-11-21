# Optional owned-fixture diagnostics: retain only the last 64 STUN packets per direction.
base_trace() {
    [ -f "$base/../../capture" ] || return 0
    trace_first=${4-}
    [ -n "$trace_first" ] || trace_first=$(od -An -j28 -N1 -tu1 "$2")
    [ "$trace_first" -ge 0 ] && [ "$trace_first" -le 3 ] || return 0
    case $1 in
        in) trace_index=${trace_in-0};trace_in=$((trace_index+1)) ;;
        out) trace_index=${trace_out-0};trace_out=$((trace_index+1)) ;;
        *) return 1 ;;
    esac
    mkdir -p "$base/capture"
    trace_path=$base/capture/control-$1-$((trace_index%64))
    cp "$2" "$trace_path"
    printf '%s %s\n' "$trace_index" "$3" > "$trace_path.time"
}
