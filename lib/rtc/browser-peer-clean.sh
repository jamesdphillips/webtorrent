browser_peer_clean() {
 trap "" INT HUP TERM;[ -z "${channel_crypto-}" ] || kill -KILL "$channel_crypto" 2>/dev/null || :;[ -z "${channel-}" ] || kill -KILL "$channel" 2>/dev/null || :;browser_turn_stop;browser_tcp_clean;stop_children "${resolver_guard-}" "${resolver-}" "${channel_crypto-}" "$dtls_guard" "$client" "$agent_guard" "$agent" $jobs;exec 4>&- 5>&- 6>&-
 if [ -f "$root/media-rejected" ];then : >"$root/media-closed";fi
}
