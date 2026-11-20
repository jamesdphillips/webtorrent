file_range() (
    exec 6< "$1" || exit 1
    dd bs=1 skip="$2" count=0 <&6 > /dev/null 2>/dev/null || exit 1
    dd bs=16384 count="$(($3/16384))" <&6 2>/dev/null || exit 1
    dd bs=1 count="$(($3%16384))" <&6 2>/dev/null
)
hash_data() (
    if [ -f "$seed_root/payload" ];then file_range "$seed_root/payload" "$1" "$2";exit;fi
    awk -v start="$1" -v size="$2" '
        start>=$1 && start<$1+$2 && size>0 {
            skip=start-$1;take=$2-skip;if(take>size)take=size
            printf "%d %.0f %.0f\n",NR-1,skip,take
            start+=take;size-=take
        }
        END{if(size)exit 1}
    ' "$seed_root/map" > "$work/hash-ranges" || exit 1
    while read -r part skip take;do
        [ -f "$seed_root/pieces/$part" ] || exit 1
        file_range "$seed_root/pieces/$part" "$skip" "$take" || exit 1
    done < "$work/hash-ranges"
)
hash_cache_build() {
    merkle_root "$2" "$3" cache "$1" "$5" < "$4"
}
hash_node() (
    level=$1;node=$2
    if [ "$level" -ge "$hash_cache_base" ];then
        dd if="$hash_cache/$level" bs=32 skip="$node" count=1 2>/dev/null
    else
        span=16384;at=0
        while [ "$at" -lt "$level" ];do span=$((span*2));at=$((at+1));done
        start=$((node*span));size=$((hash_file_size-start))
        [ "$size" -le "$span" ] || size=$span
        if [ "$size" -gt 0 ];then
            hash_data "$((hash_file_offset+start))" "$size" > "$work/hash-node" || exit 1
            [ "$(wc -c < "$work/hash-node")" -eq "$size" ] || exit 1
            v2_hash "$level" < "$work/hash-node"
        else awk 'BEGIN{for(i=0;i<32;i++)printf "%c",0}' | merkle_root 0 "$level"
        fi
    fi
)
