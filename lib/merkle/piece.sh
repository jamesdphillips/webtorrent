. "$LIB_DIR/merkle/root.sh"
. "$LIB_DIR/merkle/data.sh"
piece_geometry() {
    geometry_root=${geometry_root-$work}
    if [ -f "$geometry_root/map" ];then
        read -r position remaining height <<EOF
$(awk -v n="$1" 'NR==n+1{print;exit}' "$geometry_root/map")
EOF
    else
        position=$(($1*piece_length));remaining=$((total-position));height=
        [ "$remaining" -le "$piece_length" ] || remaining=$piece_length
    fi
}
piece_verify() (
    trap 'rm -f "$1.hash"' 0
    if [ "${#2}" -eq 64 ];then
        v2_hash "$3" < "$1" > "$1.hash" || exit 1
        digest=$(od -An -v -tx1 "$1.hash" | tr -d ' \n')
        rm -f "$1.hash"
    else
        digest=$(openssl dgst -sha1 "$1") || exit 1
        digest=${digest##* }
    fi
    [ "$digest" = "$2" ]
)
