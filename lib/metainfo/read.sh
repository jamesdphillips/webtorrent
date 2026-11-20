metainfo_read() {
	awk -v info_file="$1/info" -v plan_dir="$1" -v download="${2-}" -v version2="${3-}" -v fetch_layers="${4-}" \
		-f "$LIB_DIR/core/utf8.awk" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/core/json.awk" \
		-f "$LIB_DIR/metainfo/discovery.awk" -f "$LIB_DIR/metainfo/files.awk" -f "$LIB_DIR/metainfo/v2.awk" -f "$LIB_DIR/metainfo/info.awk" "$1/bytes"
}
