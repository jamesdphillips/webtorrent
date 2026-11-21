rtc_seed_session_launch() {
    WT_NATIVE_OFFERS=no LIB_DIR=$LIB_DIR WS_PARENT=$rtc_seed_path /bin/sh "$LIB_DIR/ws/peer-session.sh" \
        "$rtc_seed_path" "$rtc_seed_hash" "$rtc_seed_identity" 0 "$$" "$rtc_seed_url" \
        >"$rtc_seed_path/session.log" 2>&1 &rtc_seed_session=$!
}
rtc_seed_prepare() {
    rtc_seed_data=$root/rtc-seed-data;rtc_seed_trackers=$root/rtc-seed-trackers
    mkdir "$rtc_seed_data" "$rtc_seed_data/peers" "$rtc_seed_trackers" "$rtc_seed_data/workers"
    for rtc_seed_file in info info-sha info-full peer-id payload piece-length total hashes private map v2 v2-files;do
        [ ! -f "$root/$rtc_seed_file" ] || ln "$root/$rtc_seed_file" "$rtc_seed_data/$rtc_seed_file"
    done
    for rtc_seed_layer in "$root"/layer-*;do
        [ ! -f "$rtc_seed_layer" ] || ln "$rtc_seed_layer" "$rtc_seed_data/${rtc_seed_layer##*/}"
    done
    : >"$rtc_seed_data/pex-live";: >"$rtc_seed_data/dht-pid"
    rtc_seed_hash=$(od -An -v -tx1 "$root/info-sha" | tr -d ' \n')
    rtc_seed_identity=$(od -An -v -tx1 "$root/peer-id" | tr -d ' \n')
    rtc_seed_sessions=;rtc_seed_serial=0
    while IFS= read -r rtc_seed_url;do
        case $rtc_seed_url in ws://*|wss://*) ;;*) continue;;esac
        [ "$rtc_seed_serial" -lt 4 ] || break
        rtc_seed_serial=$((rtc_seed_serial+1));rtc_seed_path=$rtc_seed_trackers/$rtc_seed_serial
        mkdir "$rtc_seed_path"
        rtc_seed_session_launch
        rtc_seed_sessions="$rtc_seed_sessions $rtc_seed_session"
    done <"$root/trackers"
}
rtc_seed_publish() {
    rtc_seed_sum=$rtc_seed_retired
    for rtc_seed_counter in "$rtc_seed_data"/peers/*/uploaded;do
        [ ! -s "$rtc_seed_counter" ] || {
            read -r rtc_seed_value <"$rtc_seed_counter" || return 1
            rtc_seed_sum=$((rtc_seed_sum+rtc_seed_value))
        }
    done
    printf '%s\n' "$rtc_seed_sum" >"$root/rtc-uploaded.next"
    mv "$root/rtc-uploaded.next" "$root/rtc-uploaded"
    rtc_seed_total=$(cat "$root/uploaded")
    for rtc_seed_path in "$rtc_seed_trackers"/*;do
        [ ! -d "$rtc_seed_path" ] || {
            printf '0 0 %s\n' "$rtc_seed_total" >"$rtc_seed_path/progress.next"
            mv "$rtc_seed_path/progress.next" "$rtc_seed_path/progress"
        }
    done
}
