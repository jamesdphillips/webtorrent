. "$LIB_DIR/merkle/piece.sh"
. "$LIB_DIR/merkle/proof.sh"
. "$LIB_DIR/peer/hash-wire.sh"
. "$LIB_DIR/metainfo/read.sh"
hash_fetch_one() {
    awk -v root="$layer_root" -v base="$layer_base" -v start="$layer_index" -v count="$layer_width" -v proof="$layer_proof" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/peer/hashes.awk" -f "$LIB_DIR/peer/hash-emit.awk" > "$work/hash-request" || return 1
    peer_hash_packet 21 "$work/hash-request" || return 1
    hash_messages=0
    while :;do
        hash_messages=$((hash_messages+1));[ "$hash_messages" -le 128 ] || return 1
        peer_frame || return 1
        case $type in
            21) [ "$length" -eq 49 ] && peer_hash_packet 23 "$work/message" || return 1 ;;
            7) return 1 ;;
            22|23) break ;;
        esac
    done
    [ "$length" -ge 49 ] && [ "$type" -eq 22 ] || return 1
    dd if="$work/hash-request" of="$work/expected-fields" bs=1 skip=1 count=48 2>/dev/null || return 1
    dd if="$work/message" of="$work/received-fields" bs=1 skip=1 count=48 2>/dev/null || return 1
    cmp -s "$work/expected-fields" "$work/received-fields" || return 1
    od -An -v -tu1 "$work/message" | awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/peer/hashes.awk" -f "$LIB_DIR/peer/hash-check.awk" || return 1
    dd if="$work/message" of="$work/hash-response" bs=1 skip=49 2>/dev/null || return 1
    v2_proof "$layer_base" "$layer_index" "$layer_width" "$layer_proof" "$layer_top" "$layer_root" < "$work/hash-response" || return 1
    layer_take=$((layer_count-layer_index));[ "$layer_take" -le "$layer_width" ] || layer_take=$layer_width
    dd if="$work/hash-response" bs=32 count="$layer_take" 2>/dev/null >> "$work/fetch/layer-$layer_root"
}
hash_fetch_plan() {
    rm -rf "$work/fetch" && mkdir "$work/fetch" || return 1
    { printf 'd4:info';cat "$work/metadata";printf '12:piece layersdee'; } > "$work/fetch/source" || return 1
    od -An -v -tu1 "$work/fetch/source" > "$work/fetch/bytes" || return 1
    metainfo_read "$work/fetch" '' yes yes > "$work/fetch/json"
}
hash_fetch_layers() {
    hash_fetch_plan || return 1
    while read -r layer_root layer_base layer_top layer_count;do
        layer_width=1
        while [ "$layer_width" -lt "$layer_count" ] && [ "$layer_width" -lt 512 ];do layer_width=$((layer_width*2));done
        layer_proof=$((layer_top-layer_base-1));layer_index=0
        : > "$work/fetch/layer-$layer_root"
        while [ "$layer_index" -lt "$layer_count" ];do
            hash_fetch_one || return 1
            layer_index=$((layer_index+layer_width))
        done
    done < "$work/fetch/v2-requests"
}
