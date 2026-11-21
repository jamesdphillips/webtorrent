channel_reset_awk() { (channel_reset_awk_exec "$@"); }
channel_reset_awk_exec() {
    ice_check_awk_exec -f "$LIB_DIR/sctp/rx-defer.awk" \
        -f "$ICE_ROOT/reset-parameter.awk" -f "$ICE_ROOT/reset-packet.awk" \
        -f "$ICE_ROOT/reset-send.awk" -f "$ICE_ROOT/reset-timer.awk" \
        -f "$ICE_ROOT/reset-receive.awk" -f "$ICE_ROOT/reset-incoming.awk" -f "$ICE_ROOT/reset-reply.awk" \
        -f "$ICE_ROOT/channel-reset.awk" -f "$ICE_ROOT/channel-reset-receive.awk" \
        -f "$ICE_ROOT/channel-reset-close.awk" "$@"
}
