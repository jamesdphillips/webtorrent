stream_metrics_snapshot() { pair_record_snapshot "$1" "$work/metrics" 26; }
stream_wait_file() {
    until [ -f "$1" ];do
        if [ -f "$work/a/stream.status" ];then
            printf 'FAIL: adapter exited before graceful reset shutdown: ' >&2
            cat "$work/a/stream.status" >&2;return 1
        fi
        kill -0 "$adapter";pair_pump
    done
}
