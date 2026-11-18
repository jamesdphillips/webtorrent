metadata_event() {
	od -An -v -tu1 "$work/message" > "$work/extension-bytes" || return 1
	awk -v old_id="$remote_id" -v old_size="$metadata_size" -v wanted="$part" \
		-v block_file="$work/metadata-block" -f "$LIB_DIR/core/bencode.awk" \
		-f "$LIB_DIR/peer/metadata.awk" "$work/extension-bytes"
}
