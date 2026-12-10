# A fixture shim queues original packets and context, without changing timers.
sed 's/^browser_receive_packet() {/browser_receive_packet_native() {/' "$LIB_DIR/rtc/browser-receive.sh" >"$base/runtime/receive-native.sh"
rm "$base/runtime/browser-receive.sh"
printf '. "%s/receive-native.sh"\n' "$base/runtime" >"$base/runtime/browser-receive.sh"
# The tick wrapper must be loaded after its original definition.
sed 's/^browser_receive_tick() {/browser_receive_tick_native() {/' "$LIB_DIR/rtc/browser-receive-open.sh" >"$base/runtime/receive-open-native.sh"
rm "$base/runtime/browser-receive-open.sh"
{
 printf '. "%s/receive-open-native.sh"\n' "$base/runtime"
 printf '. "%s/hold.sh"\n' "$EARLY_RESTART_ROOT"
} >"$base/runtime/browser-receive-open.sh"
