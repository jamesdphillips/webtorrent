channel_stream_send() {
 stream_message_bytes=$(wc -c <"$stream/input")||return 1
 stream_message_limit=4096
 if [ -f "$root/sctp" ];then
  read -r stream_peer_port stream_message_limit <"$root/sctp"||return 1
  [ "$stream_message_limit" -ge 1 ]&&[ "$stream_message_limit" -le 65536 ]||return 1
  [ "$stream_message_limit" -le 4096 ]||stream_message_limit=4096
 fi
 stream_take=$((stream_message_bytes-stream_offset))
 [ "$stream_take" -gt 0 ]||return 1
 [ "$stream_take" -le "$stream_message_limit" ]||stream_take=$stream_message_limit
 dd if="$stream/input" of="$stream/send" bs=1 skip="$stream_offset" count="$stream_take" 2>/dev/null||return 1
 hex=$(od -An -v -tx1 "$stream/send"|tr -d ' \n')||return 1
 stream_send_status=0;channel_stream_command send "$sid" 53 "$hex"||stream_send_status=$?
 case $stream_send_status in
  0)
   stream_offset=$((stream_offset+stream_take))
   if [ "$stream_offset" -eq "$stream_message_bytes" ];then
    rm "$stream/input"||return 1;stream_offset=0;printf '\n' >&5
   fi;;
  2) :;;
  *) return 1;;
 esac
}
