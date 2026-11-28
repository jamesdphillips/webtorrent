traffic_wait "$contact/transport.ready";traffic_wait "$answer/transport.ready"
awk 'BEGIN{for(i=0;i<512;i++)printf "%c",i%256}' >"$base/payload"
cat "$base/payload" >"$contact/send"
dd if="$answer/receive" of="$base/b.payload" bs=1 count=512 2>/dev/null
cmp "$base/payload" "$base/b.payload"
cat "$base/payload" >"$answer/send"
dd if="$contact/receive" of="$base/a.payload" bs=1 count=512 2>/dev/null
cmp "$base/payload" "$base/a.payload"
media_signal "$contact" 1 remove;traffic_wait "$contact/restart.out.ready"
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";media_signal "$answer" 1 remote-offer
traffic_wait "$answer/restart.out.ready"
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";media_signal "$contact" 1 remote-answer
wait "$left";left=;wait "$right";right=
for side in a b;do
 [ -f "$base/$side/media-negotiated" ];[ -f "$base/$side/media-closed" ]
 [ "$(cat "$base/$side/owner.status")" = 0 ];[ "$(cat "$base/$side/owner.phase")" = media ]
 read -r actor <"$base/$side/stream.owner"
 if kill -0 "$actor" 2>/dev/null;then exit 1;fi
done
printf 'PASS: connected byte-stream wrappers verify duplex binary bytes and exit cleanly on media rejection without shutdown hang\n'
