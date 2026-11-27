native_transfer(){
 send_base=$1;receive_base=$2;send_file=$3;lane=$4
 read -r send_index <"$send_base/controller-out"||return 1
 [ ! -f "$send_base/out/$send_index" ]||return 1
 cat "$send_base/peer.address" "$send_file" >"$send_base/out/.next"||return 1
 mv "$send_base/out/.next" "$send_base/out/$send_index"||return 1
 printf '%s\n' "$(((send_index+1)%32))" >"$send_base/controller-out"||return 1
 counter=$receive_base/controller-in
 [ "$lane" != stun ]||counter=$receive_base/stun-in
 read -r receive_index <"$counter"||return 1
 native_wait "$receive_base/$lane/$receive_index" "$listener"||return 1
 dd if="$receive_base/$lane/$receive_index" of="$native/from" bs=28 count=1 2>/dev/null||return 1
 cmp "$send_base/local.address" "$native/from"||return 1
 dd if="$receive_base/$lane/$receive_index" of="$native/received" bs=28 skip=1 2>/dev/null||return 1
 cmp "$send_file" "$native/received"||return 1
 rm "$receive_base/$lane/$receive_index"||return 1
 printf '%s\n' "$(((receive_index+1)%32))" >"$counter"||return 1
}
