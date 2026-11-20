# Stateful checklist functions; callers authenticate packets before delivering fields.
ice_check_awk() ( ice_check_awk_exec "$@"; )
ice_check_awk_exec() {
	LC_ALL=C;export LC_ALL
	exec awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" \
	-f "$LIB_DIR/ice/check/pairs.awk" -f "$LIB_DIR/ice/check/prepare.awk" \
	-f "$LIB_DIR/ice/check/role.awk" -f "$LIB_DIR/ice/check/foundation.awk" -f "$LIB_DIR/ice/check/valid.awk" \
	-f "$LIB_DIR/ice/check/nomination.awk" -f "$LIB_DIR/ice/check/transaction.awk" \
	-f "$LIB_DIR/ice/check/receive.awk" -f "$LIB_DIR/ice/check/queue.awk" \
	-f "$LIB_DIR/ice/check/remote.awk" -f "$LIB_DIR/ice/check/wire.awk" \
	-f "$LIB_DIR/ice/check/fields.awk" -f "$LIB_DIR/ice/check/candidate.awk" \
	-f "$LIB_DIR/ice/check/admit.awk" "$@"
}
