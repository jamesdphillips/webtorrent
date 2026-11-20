. "$LIB_DIR/merkle/tree.sh"
. "$LIB_DIR/peer/hash-wire.sh"
hash_body() (
    [ "$hash_valid" -eq 1 ] && [ -f "$seed_root/v2-files" ] || exit 1
    read -r declared_root hash_file_offset hash_file_size hash_top <<EOF
$(awk -v root="$hash_root" '$1==root{print;exit}' "$seed_root/v2-files")
EOF
    [ "$declared_root" = "$hash_root" ] || exit 1
    piece_base=$(cat "$seed_root/v2") || exit 1
    [ "$hash_base" -eq 0 ] || [ "$hash_base" -eq "$piece_base" ] || exit 1
    [ "$hash_base" -lt "$hash_top" ] && [ "$hash_proof" -lt "$((hash_top-hash_base))" ] || exit 1
    span=1;level=$hash_base
    while [ "$level" -lt "$hash_top" ];do span=$((span*2));level=$((level+1));done
    [ "$((hash_index+hash_length))" -le "$span" ] || exit 1
    hash_cache=$work/tree-$hash_root;hash_cache_base=$piece_base
    [ "$hash_top" -gt "$piece_base" ] || hash_cache_base=0
    if [ ! -d "$hash_cache" ];then
        source=$seed_root/layer-$hash_root
        if [ "$hash_top" -le "$piece_base" ];then
            hash_data "$hash_file_offset" "$hash_file_size" > "$work/hash-data" || exit 1
            [ "$(wc -c < "$work/hash-data")" -eq "$hash_file_size" ] || exit 1
            merkle_leaves < "$work/hash-data" > "$work/hash-source" || exit 1
            source=$work/hash-source
        fi
        hash_cache_build "$hash_cache" "$hash_cache_base" "$hash_top" "$source" "$hash_root" || exit 1
    fi
    if [ "$hash_base" -ge "$hash_cache_base" ];then
        dd if="$hash_cache/$hash_base" of="$work/hash-body" bs=32 skip="$hash_index" count="$hash_length" 2>/dev/null || exit 1
    else
        bytes=$((hash_file_size-hash_index*16384));[ "$bytes" -le "$((hash_length*16384))" ] || bytes=$((hash_length*16384))
        : > "$work/hash-body" || exit 1
        if [ "$bytes" -gt 0 ];then
            hash_data "$((hash_file_offset+hash_index*16384))" "$bytes" > "$work/hash-data" || exit 1
            [ "$(wc -c < "$work/hash-data")" -eq "$bytes" ] || exit 1
            merkle_leaves < "$work/hash-data" > "$work/hash-body" || exit 1
        fi
        count=$(($(wc -c < "$work/hash-body")/32))
        while [ "$count" -lt "$hash_length" ];do
            awk 'BEGIN{for(i=0;i<32;i++)printf "%c",0}' >> "$work/hash-body" || exit 1
            count=$((count+1))
        done
    fi
    count=$hash_length;levels=0
    while [ "$count" -gt 1 ];do count=$((count/2));levels=$((levels+1));done
    extra=$((hash_proof-levels+1));[ "$extra" -ge 0 ] || extra=0
    count=$extra;level=$((hash_base+levels));node=$((hash_index/hash_length))
    while [ "$count" -gt 0 ];do
        if [ "$((node%2))" -eq 0 ];then uncle=$((node+1));else uncle=$((node-1));fi
        hash_node "$level" "$uncle" >> "$work/hash-body" || exit 1
        node=$((node/2));level=$((level+1));count=$((count-1))
    done
    [ "$(wc -c < "$work/hash-body")" -eq "$(((hash_length+extra)*32))" ]
)
peer_hashes() {
    [ "$length" -eq 49 ] || return 1
    od -An -v -tu1 "$work/message" | awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/peer/hashes.awk" -f "$LIB_DIR/peer/hash-plan.awk" > "$work/hash-plan" || return 1
    read -r hash_valid hash_root hash_base hash_index hash_length hash_proof < "$work/hash-plan"
    hash_kind=23
    if hash_body;then hash_kind=22;fi
    if [ "$hash_kind" -eq 22 ];then peer_hash_packet 22 "$work/message" "$work/hash-body"
    else peer_hash_packet 23 "$work/message";fi
}
