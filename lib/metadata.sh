metadata_event() {
    od -An -v -tu1 "$work/message" > "$work/extension-bytes" || return 1
    awk -v old_id="$remote_id" -v old_size="$metadata_size" -v wanted="$part" \
        -v block_file="$work/metadata-block" -f "$SRC_DIR/../lib/utf8.awk" \
        -f "$SRC_DIR/../lib/bencode.awk" -f "$SRC_DIR/../lib/bencode-json.awk" \
        -f "$SRC_DIR/metadata.awk" "$work/extension-bytes"
}
