stream_metrics_snapshot() {
    while :;do
        [ -f "$1" ]||return 1
        cat "$1" >"$work/metrics"||return 1
        awk 'NR==1&&NF==26{ok=1}END{exit !(NR==1&&ok)}' "$work/metrics"&&return 0
        pair_pump
    done
}
stream_wait_file() {
    until [ -f "$1" ];do
        if [ -f "$work/a/stream.status" ];then
            printf 'FAIL: adapter exited before graceful reset shutdown: ' >&2
            cat "$work/a/stream.status" >&2;return 1
        fi
        kill -0 "$adapter";pair_pump
    done
}
