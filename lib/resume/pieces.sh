resume_prepare() {
	resume_open "$state" || return 1
	index=0
	piece_length=$(cat "$work/piece-length")
	total=$(cat "$work/total")
	mkdir "$work/pieces" || return 1
	while IFS= read -r expected; do
		remaining=$((total-index*piece_length))
		[ "$remaining" -le "$piece_length" ] || remaining=$piece_length
		resume_load "$expected" "$remaining" "$work/pieces/$index" || :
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
