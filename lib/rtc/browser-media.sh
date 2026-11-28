browser_media_probe() {
 awk -v change=remove -v kind="$1" -v initial="${4-no}" -f "$ICE_ROOT/restart-validate.awk" "$2" "$3" >"$root/media-plan"
}
browser_media_describe() {
 media_target=$2
 read -r media_proto media_format media_mid <"$root/media-plan"||return 1
 media_time=$(sed -n '2p' "$root/media-plan")||return 1
 [ "$media_mid" != - ]||media_mid=${mid-0}
 local_sdp_version=$((${local_sdp_version-0}+1))
 {
  printf 'v=0\no=- 1 %s IN IP4 0.0.0.0\ns=-\n%s\n' "$local_sdp_version" "$media_time"
  printf 'm=application 0 %s %s\na=mid:%s\n' "$media_proto" "$media_format" "$media_mid"
 } >"$media_target"
}
browser_media_publish() {
 cp "$root/media-local.sdp" "$root/restart.out.next"&&mv "$root/restart.out.next" "$root/restart.out.sdp"||return 1
 printf '%s %s\n' "$restart_serial" "$1" >"$root/restart.out.meta"||return 1
 printf '%s\n' "$restart_serial" >"$root/restart.out.ready"
}
browser_media_close() {
 printf '%s\n' "$restart_serial" >"$root/media-rejected"
 rm -f "$root/media-pending"
}
browser_media_initial() {
 media_source=$root/$1.sdp;media_reference=$media_source
 [ "$1" != answer ]||media_reference=$root/offer.sdp
 browser_media_probe "$1" "$media_reference" "$media_source" yes||return 2
 if [ "$1" = offer ];then
  read -r ignored ignored mid <"$root/media-plan"||return 1
  [ "$mid" != - ]||mid=0
  browser_media_describe "$media_source" "$root/answer.sdp"||return 1
 fi
 : >"$root/media-rejected";: >"$root/answer-ready"
}
browser_media_poll() {
 [ -s "$root/restart.request" ]||return 2
 read -r media_serial media_kind media_extra <"$root/restart.request"||return 2
 case $media_serial in ''|*[!0-9]*|0|0*|???????????*) return 2;;esac
 [ "$media_serial" -le 2147483647 ]&&[ -z "$media_extra" ]||return 2
 if [ "$media_kind" = remove ];then
  case $restart_state in idle|failed) ;;*) return 2;;esac
  [ "$media_serial" -gt "$restart_serial" ]&&[ -f "$root/dtls-started" ]||return 2
  awk -v mid="$mid" '/^m=/{print $3,$4,mid;exit}' "$remote_sdp" >"$root/media-plan"
  printf '%s\n' "$(sed -n '/^t=/{p;q;}' "$remote_sdp")" >>"$root/media-plan"
  browser_media_describe "$remote_sdp" "$root/media-local.sdp"||return 1
  rm "$root/restart.request";restart_serial=$media_serial
  restart_state=await-media-answer;restart_limit=$(($(transport_now "$udp_binary")+50000))
  : >"$root/media-pending"
  browser_media_publish offer;return
 fi
 case $media_kind in
 remote-offer) [ "$media_serial" -gt "$restart_serial" ]||return 2;;
 remote-answer)
  case $restart_state in await-answer|await-update-answer|await-media-answer) ;;*) return 2;;esac
  [ "$media_serial" = "$restart_serial" ]||return 2;;
 *) return 2;;esac
 if ! browser_media_probe "${media_kind#remote-}" "$remote_sdp" "$root/restart.in.sdp";then
  if [ "$media_kind:$restart_state" = remote-answer:await-media-answer ];then
   rm "$root/restart.request";printf '%s invalid-answer\n' "$media_serial" >"$root/restart.rejected";return
  fi
  return 2
 fi
 rm "$root/restart.request";restart_serial=$media_serial
 if [ "$media_kind" = remote-offer ];then
  browser_media_describe "$root/restart.in.sdp" "$root/media-local.sdp"&&browser_media_publish answer||return 1
 fi
 : >"$root/media-negotiated";browser_media_close
 printf '%s\n' "$restart_serial" >"$root/restart.done"
}
