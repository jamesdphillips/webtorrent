# Stateful checklist functions; callers authenticate packets before delivering fields.
ice_check_awk() ( ice_check_awk_exec "$@"; )
ice_check_awk_exec() {
	LC_ALL=C;export LC_ALL
	for ice_module in connection-loss connection transport admit candidate fields wire remote queue receive transaction bind nomination valid foundation role prepare pairs;do
		set -- -f "$LIB_DIR/ice/check/$ice_module.awk" "$@"
	done
	exec awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" "$@"
}
