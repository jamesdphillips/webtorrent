. "$LIB_DIR/merkle/piece.sh"
verify_pieces() {
	piece=0
	piece_length=$(cat "$work/piece-length")
	total=$(cat "$work/total")
	while IFS= read -r expected; do
		piece_geometry "$piece" || return 1
		dd if="$work/payload" of="$work/check-piece" bs=1 skip="$position" count="$remaining" 2>/dev/null || return 1
		piece_verify "$work/check-piece" "$expected" "$height" || return 1
		piece=$((piece + 1))
	done < "$work/hashes"
}
seed_download() {
	if [ "$resume" = yes ]; then resume_http_open || return 1; fi
	seed_attempt && return 0
	[ "$resume" = yes ] && [ "$http_retry" = yes ] || return 1
	seed_attempt
}
seed_attempt() {
	: > "$work/payload"
	while IFS="$tab" read -r index size path suffix; do
		case $seed in
			*/) url=$seed$suffix ;;
			*) if [ "$multi" = yes ]; then url=$seed/$suffix; else url=$seed; fi ;;
		esac
		printf 'webtorrent: fetching %s\n' "$path" >&2
		if [ "$size" -eq 0 ]; then : > "$work/data/$index"
		elif [ "$resume" = yes ]; then resume_http_fetch "$url" "$size" "$work/data/$index" || return 1
		else fetch_file "$url" "$size" "$work/data/$index" || return 1
		fi
		[ "$(wc -c < "$work/data/$index")" -eq "$size" ] || return 1
		cat "$work/data/$index" >> "$work/payload" || return 1
	done < "$work/files"
	if verify_pieces; then return 0; fi
	if [ "$resume" = yes ]; then
		http_retry=$http_reused
		rm -f "$http_directory/"*.part
		http_reused=no
	fi
	return 1
}
torrent_download() {
	mkdir "$work/data" || exit 1
	name=$(cat "$work/name")
	if [ "$stream" = no ]; then
		[ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
	fi
	multi=$(cat "$work/multi")
	tab=$(printf '\t')
	downloaded=no
	from_cache=no
	if [ "$resume" = yes ]; then
		. "$LIB_DIR/resume/store.sh"
		. "$LIB_DIR/resume/pieces.sh"
		. "$LIB_DIR/resume/http.sh"
		resume_prepare || fail 'cannot prepare resume cache'
		if resume_complete; then downloaded=yes; from_cache=yes; fi
	fi
	while IFS= read -r seed; do
		[ "$downloaded" = no ] || break
		if seed_download; then downloaded=yes; break; fi
		printf 'webtorrent: seed failed length or piece checks; trying next\n' >&2
	done < "$work/seeds"
	if [ "$downloaded" = no ] || [ "$from_cache" = yes ]; then
		. "$LIB_DIR/torrent/peers.sh"
		if [ "$from_cache" = no ]; then
			if [ "$(cat "$work/total")" -eq 0 ]; then : > "$work/payload"
			else peer_download || fail 'no source supplied verified torrent data'
			fi
		fi
		position=0
		while IFS="$tab" read -r index size path suffix; do
			dd if="$work/payload" of="$work/data/$index" bs=1 skip="$position" count="$size" 2>/dev/null || exit 1
			[ "$(wc -c < "$work/data/$index")" -eq "$size" ] || fail 'short verified payload'
			position=$((position+size))
		done < "$work/files"
	fi
	if [ "$stream" = yes ]; then
		largest=0; selected=1
		while IFS="$tab" read -r index size path suffix; do
			if [ "$size" -gt "$largest" ]; then largest=$size; selected=$index; fi
		done < "$work/files"
		cat "$work/data/$selected"
		return
	fi
	mkdir -p "$out" || exit 1
	[ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
	stage=$(mktemp -d "$out/.webtorrent.XXXXXXXX") || exit 1
	if [ "$multi" = yes ]; then
		mkdir "$stage/$name" || exit 1
		while IFS="$tab" read -r index size path suffix; do
			mkdir -p "$(dirname "$stage/$name/$path")" || exit 1
			[ ! -e "$stage/$name/$path" ] || fail 'colliding output paths'
			mv "$work/data/$index" "$stage/$name/$path" || exit 1
		done < "$work/files"
	else mv "$work/data/1" "$stage/$name" || exit 1
	fi
	[ ! -e "$out/$name" ] && [ ! -L "$out/$name" ] || fail 'output already exists'
	mv "$stage/$name" "$out/$name" || exit 1
	printf 'webtorrent: downloaded and verified %s\n' "$out/$name" >&2
}
