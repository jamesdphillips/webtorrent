. "$ICE_ROOT/browser-update-description.sh"
browser_update_tick() {
 case $restart_state in
  update-offer)
   browser_update_describe offer||return 1
   restart_state=await-update-answer;return;;
  await-update-answer) return 0;;
 esac
 if [ "$restart_state" = update-answer ]&&[ -f "$restart_stage/association-change" ];then
  browser_update_describe answer||return 1;restart_state=update-apply;return
 fi
 peer_limit_code=0;browser_peer_settings||peer_limit_code=$?
 case $peer_limit_code in 0) ;;2) return 0;;*) return 1;;esac
 [ "$restart_state" != update-answer ]||browser_update_describe answer||return 1
 cp "$restart_stage/remote.sdp" "$root/remote-current.next"&&mv "$root/remote-current.next" "$root/remote-current.sdp"||return 1
 rm -f "$root/association-transition"
 restart_state=idle
 printf '%s\n' "$restart_serial" >"$root/restart.done"
}
