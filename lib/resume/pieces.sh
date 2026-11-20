resume_prepare() {
	resume_open "$state" || return 1
	index=0
	piece_length=$(cat "$work/piece-length")
	total=$(cat "$work/total")
	mkdir "$work/pieces" || return 1
	while IFS= read -r expected; do
		piece_geometry "$index" || return 1
		resume_load "$expected" "$remaining" "$work/pieces/$index" "$height" || :
		index=$((index+1))
	done < "$work/hashes"
}
resume_complete() {
	index=0; : > "$work/payload"
	while IFS= read -r expected; do
		[ -f "$work/pieces/$index" ] || return 1
		cat "$work/pieces/$index" >> "$work/payload" || return 1
		index=$((index+1))
	done < "$work/hashes"
	verify_pieces
}
