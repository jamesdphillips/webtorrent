for side in a b;do
 mkdir "$base/ordinary-$side"
 for file in dtls-actors selected active-bases ufrag password cert.pem tls-id;do cp "$base/$side/$file" "$base/ordinary-$side/$file";done
done
identity_signal "$answer" 2 tls-id;identity_wait "$answer" restart.out.ready 2
cmp "$answer/cert.pem" "$base/ordinary-b/cert.pem"
traffic_roundtrip 4
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";identity_signal "$contact" 2 remote-offer
identity_wait "$contact" restart.out.ready 2
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";identity_signal "$answer" 2 remote-answer
identity_wait "$contact" restart.done 2;identity_wait "$answer" restart.done 2
for side in a b;do
 for file in selected active-bases ufrag password;do cmp "$base/$side/$file" "$base/ordinary-$side/$file";done
 ! cmp -s "$base/$side/tls-id" "$base/ordinary-$side/tls-id"||exit 1
 cmp "$base/$side/channel.ids" "$tracker/restart-$([ "$side" = a ]&&printf client||printf answer)/channel.ids"
 [ "$(cat "$base/$side/dtls-generation")" = 2 ];[ ! -f "$base/$side/wire-map/failed" ]
done
cmp "$answer/cert.pem" "$base/ordinary-b/cert.pem"
traffic_roundtrip 5
