set -eu
. "$LIB_DIR/core/frame.sh"
. "$LIB_DIR/core/clock.sh"
mkdir "$WS_WORK/rx"
while frame_read "$WS_WORK/rx";do
    if [ "${WT_HANDLER-}" = peer-receive.awk ];then
        : >"$WS_WORK/rx/pending"
        for slot in 1 2 3 4;do
            if [ -f "$WS_WORK/outgoing$slot.pending" ];then
                { printf 'pending %s ' "$slot";cat "$WS_WORK/outgoing$slot.pending"; } >>"$WS_WORK/rx/pending"
            else printf 'pending %s - -\n' "$slot" >>"$WS_WORK/rx/pending";fi
        done
    fi
    if [ "${WT_CLOCK-no}" = yes ];then printf 'time %s\n' "$(transport_now "$WS_WORK/pipe")";fi
    [ "${WT_HANDLER-}" != peer-receive.awk ] || cat "$WS_WORK/rx/pending"
    od -An -v -tu1 "$WS_WORK/rx/payload"
done |
{
set --
[ "${WT_HANDLER-}" != peer-receive.awk ] || set -- -f "$WS_ROOT/peer-outgoing.awk"
awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/utf8.awk" -f "$WS_ROOT/state.awk" \
    -f "$WS_ROOT/receive.awk" -f "$WS_ROOT/event.awk" -f "$WS_ROOT/upgrade.awk" \
    -f "$JSON_ROOT/parse.awk" -f "$JSON_ROOT/string.awk" -f "$JSON_ROOT/quote.awk" \
    -f "$WS_ROOT/tracker-state.awk" -f "$WS_ROOT/tracker-message.awk" \
    "$@" -f "$WS_ROOT/${WT_HANDLER:-tracker-live-receive.awk}"
}
