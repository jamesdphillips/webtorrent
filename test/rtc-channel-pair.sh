. "${PROJECT_TEST_ROOT-$LIB_DIR/../test}/rtc-record-snapshot.sh"
pair_pump() {
    [ "$(transport_now "$work/clock")" -lt "$deadline" ]||return 1
    kill -0 "$left"&&kill -0 "$right"||return 1
    for direction in a b;do
        peer=b;[ "$direction" != b ] || peer=a
        [ -f "$work/$direction/wire" ] && [ ! -f "$work/$direction/hold" ] || continue
        read -r offset <"$work/$direction/offset"||return 1
        total=$(wc -c <"$work/$direction/wire")||return 1
        if [ "$total" -gt "$offset" ];then
            dd if="$work/$direction/wire" bs=1 skip="$offset" count="$((total-offset))" \
                2>/dev/null >>"$work/$peer/app.out"||return 1
            printf '%s\n' "$total" >"$work/$direction/offset"||return 1
        fi
    done
    sleep .01
}
pair_record_snapshot() { rtc_record_snapshot "$1" "$2" "$3" pair_pump; }
pair_wait_file() { until [ -f "$1" ];do pair_pump;done; }
pair_command() { pair_expect=ACCEPTED;pair_request "$@"; }
pair_reject() { pair_expect=REJECTED;pair_request "$@"; }
pair_request() {
    side=$1;shift
    read -r request <"$work/$side/request"
    printf '%s\n' "$*" >"$work/$side/commands/.next"
    mv "$work/$side/commands/.next" "$work/$side/commands/$request"
    pair_wait_file "$work/$side/responses/$request"
    if [ "$(cat "$work/$side/responses/$request")" != "$pair_expect" ];then
        printf 'FAIL: %s channel response expected %s\n' "$side" "$pair_expect" >&2;return 1
    fi
    printf '%s\n' "$((request+1))" >"$work/$side/request"
}
pair_notice() {
    notice_side=$1;notice_type=$2;notice_payload=$3;notice_sid=${4-0}
    read -r notice_serial <"$work/$notice_side/notice"
    notice_path=$work/$notice_side/messages/$(((notice_serial-1)%64))
    pair_wait_file "$notice_path.ready"
    read -r seen kind sid ppid size label protocol <"$notice_path.meta"
    [ "$seen" -eq "$notice_serial" ] && [ "$kind" = "$notice_type" ] && [ "$sid" -eq "$notice_sid" ]
    cmp "$notice_payload" "$notice_path.data"
    printf '%s %s %s %s\n' "$notice_side" "$seen" "$kind" "$size" >>"$work/notices"
    rm "$notice_path.ready" "$notice_path.meta" "$notice_path.data"
    pair_command "$notice_side" consume "$notice_serial"
    printf '%s\n' "$((notice_serial+1))" >"$work/$notice_side/notice"
}
pair_state() {
    until awk -v state="$2" '$7==state{ok=1}END{exit !ok}' "$work/$1/channel.stats";do pair_pump;done
}
pair_send_close() {
    close_side=$1
    : >"$work/$close_side/hold"
    pair_command "$close_side" send 0 53 "$hex"
    pair_command "$close_side" close 0
    pair_record_snapshot "$work/$close_side/app.metrics" "$work/metrics" 26
    awk '$2>0&&$8>0{ok=1}END{exit !ok}' "$work/metrics"
    for turn in 1 2 3 4 5;do pair_pump;done
    for target in a b;do
        read -r held_serial <"$work/$target/notice"
        [ ! -f "$work/$target/messages/$(((held_serial-1)%64)).ready" ]
    done
    rm "$work/$close_side/hold"
}
