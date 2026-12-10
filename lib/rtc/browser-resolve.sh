browser_resolve_plan() {
	: >"$root/resolved.next"||return 1
	while read -r foundation priority host port type tcp;do
		"$udp_binary" resolve "$host" "$port" all >"$root/addresses" &resolver=$!
		if [ "${browser_early-no}" = yes ];then
   (exec 5>&-;watch_parent "$$" "$resolver") &resolver_guard=$!
   while kill -0 "$resolver" 2>/dev/null;do browser_early_tick||return 1;sleep .01;done
  fi
		code=0;wait "$resolver"||code=$?;resolver=
  stop_children "${resolver_guard-}";resolver_guard=
		[ "$code" -eq 0 ]||continue
		records=$(($(wc -c <"$root/addresses")/28));index=0
		while [ "$index" -lt "$records" ];do
			endpoint=$(dd if="$root/addresses" bs=28 skip="$index" count=1 2>/dev/null|od -An -v -tu1|awk -f "$ICE_ROOT/endpoint.awk") || return 1
			printf '%s %s %s %s%s\n' "$foundation" "$priority" "$endpoint" "$type" "${tcp:+ $tcp}" >>"$root/resolved.next"||return 1
			index=$((index+1))
		done
	done <"$root/remote-plan"
	mv "$root/resolved.next" "$root/resolved"&&: >"$root/remote-ready"
}
