browser_wire_tick() {
	wire_id=0;wire_bytes=0
	[ ! -f "$root/wire-map/failed" ] || return 0
	if od -An -v -tu1 "$udp_dir/body" | awk -v directory="$root/wire-map" \
		-v cipher="$(od -An -v -tu1 "$root/dtls-info")" -f "$LIB_DIR/core/bytes.awk" \
		-f "$LIB_DIR/dtls/wire.awk" -f "$LIB_DIR/dtls/map.awk" >"$root/wire-map/result";then
		read -r wire_id wire_bytes <"$root/wire-map/result"
		[ "$wire_id" -eq 0 ] || rm "$root/wire-map/$((wire_id%64))"
	else
		printf '1\n' >"$root/wire-map/failed"
		rm -f "$root/wire-map/result"
	fi
}
