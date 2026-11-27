. "$ICE_ROOT/browser-description.sh"
mid=0;own_ufrag=abcd;own_password=abcdefghijklmnopqrstuvwx
browser_description offer
check "$(awk '/^m=/{print $3}' "$root/offer.sdp")" UDP/DTLS/SCTP 'UDP default in mixed offer'
check "$(awk '/^a=connection:/{n++}END{print n+0}' "$root/offer.sdp")" 0 'no TCP connection attribute for UDP'
description_bases=$root/tcp-bases
sed -n '2,4p' "$root/bases" >"$description_bases"
browser_description offer
check "$(awk '/^m=/{print $3}' "$root/offer.sdp")" TCP/DTLS/SCTP 'TCP-only default'
check "$(awk '/^a=connection:/{print}' "$root/offer.sdp")" a=connection:new 'new TCP association'
awk -v dir="$root" -f "$ICE_ROOT/browser-offer.awk" "$root/offer.sdp" >"$root/roundtrip"
check "$(awk '{print $6}' "$root/roundtrip"|tr '\n' ' ')" 'active passive so ' 'generated TCP role roundtrip'
{ cat "$description_bases";sed -n '1p' "$root/bases"; } >"$root/reordered"
description_bases=$root/reordered
browser_description offer
check "$(awk '/^m=/{print $3}' "$root/offer.sdp")" UDP/DTLS/SCTP 'prefer UDP even after TCP candidates'
description_bases=$root/tcp-bases
. "$ICE_ROOT/browser-restart-input.sh"
restart_stage=$root/restart;restart_serial=2
mkdir -p "$restart_stage/gather"
cp "$description_bases" "$restart_stage/gather/bases"
for id in 2 3 4;do mkdir "$restart_stage/gather/base$id";done
browser_restart_alias
awk '{$1+=512;print}' "$description_bases" >"$work/aliases"
cmp "$work/aliases" "$restart_stage/new-bases";checks=$((checks+1))
for id in 514 515 516;do check "$(test -d "$root/base$id"&&printf yes||printf no)" yes 'restart candidate alias';done
