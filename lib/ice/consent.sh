. "$LIB_DIR/ice/check.sh"
ice_consent_awk() ( ice_consent_awk_exec "$@"; )
ice_consent_awk_exec() {
    ice_check_awk_exec -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/ice/consent.awk" "$@"
}
