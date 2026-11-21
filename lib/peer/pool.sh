. "$LIB_DIR/merkle/piece.sh"
peer_pool_discover() { :; }
peer_pool_pending() { return 1; }
peer_pool_release() { :; }
peer_pool_collect() {
	[ -s "$1/pex-state" ] || return 0
	[ -f "$work/pex-state" ] || : > "$work/pex-state"
	awk '!seen[$1 SUBSEP $2]++ && ++n<=256' "$work/pex-state" "$1/pex-state" > "$work/pex-next" &&
		mv "$work/pex-next" "$work/pex-state"
}
peer_pool_stop() {
	stop_children $peer_jobs
	peer_jobs=
	for pool_job in $pool_jobs;do
		peer_pool_release "$work/downloads/${pool_job%%:*}"
		peer_pool_collect "$work/downloads/${pool_job%%:*}"
	done
	pool_jobs=
}
peer_pool_assign() {
	IFS= read -r pool_offer < "$pool_dir/offers"
	pool_index=0
	while IFS= read -r pool_hash;do
		if [ ! -f "$work/pieces/$pool_index" ] && [ ! -f "$work/owners/$pool_index" ] &&
			{ [ "$pool_offer" = all ] || grep -Fx "$pool_index" "$pool_dir/offers" >/dev/null; };then
			piece_geometry "$pool_index" || return 1
			pool_size=$remaining
			rm "$pool_dir/ready"
			printf '%s\n' "$pool_id" > "$work/owners/$pool_index"
			printf '%s %s %s %s\n' "$pool_index" "$pool_hash" "$pool_size" "$height" > "$pool_dir/task-next"
			mv "$pool_dir/task-next" "$pool_dir/task"
			return 0
		fi
		pool_index=$((pool_index+1))
	done < "$work/hashes"
	return 1
}
peer_pool_run() {
	rm -rf "$work/downloads" "$work/owners"
	mkdir -p "$work/downloads" "$work/owners"
	: > "$work/pex-live"
	awk '!seen[$1 SUBSEP $2]++' "$work/peers" > "$work/queue"
	exec 5< "$work/queue"
	pool_jobs=;peer_jobs=;pool_serial=0;pool_eof=no
	while :;do
		pool_now=$(transport_now "$work/udp-pipe") || { peer_pool_stop;exec 5<&-;return 1; }
		printf '%s\n' "$pool_now" > "$work/now-next";mv "$work/now-next" "$work/now"
		pool_alive=;pool_ids=;pool_pids=;pool_count=0
		for pool_job in $pool_jobs;do
			pool_id=${pool_job%%:*};pool_pid=${pool_job#*:};pool_dir=$work/downloads/$pool_id
			pool_activity=$(cat "$pool_dir/activity" 2>/dev/null || cat "$pool_dir/since")
			if [ "$((pool_now-pool_activity))" -ge 120000 ];then kill "$pool_pid" 2>/dev/null || :;fi
			if kill -0 "$pool_pid" 2>/dev/null;then
				pool_alive="$pool_alive $pool_job";pool_ids="$pool_ids $pool_id"
				pool_pids="$pool_pids $pool_pid";pool_count=$((pool_count+1))
			else
				wait "$pool_pid" 2>/dev/null || :
				peer_pool_release "$pool_dir";peer_pool_collect "$pool_dir";rm -rf "$pool_dir"
			fi
		done
		pool_jobs=$pool_alive;peer_jobs=$pool_pids
		: > "$work/pex-live-next"
		for pool_job in $pool_jobs;do
			cat "$work/downloads/${pool_job%%:*}/contact" >> "$work/pex-live-next" 2>/dev/null || :
		done
		mv "$work/pex-live-next" "$work/pex-live"
		for pool_owner in "$work"/owners/*;do
			[ -f "$pool_owner" ] || continue
			IFS= read -r pool_id < "$pool_owner"
			case " $pool_ids " in *" $pool_id "*) [ ! -f "$work/pieces/${pool_owner##*/}" ] || rm "$pool_owner" ;; *) rm "$pool_owner" ;; esac
		done
		set -- "$work"/pieces/*
		if [ "$#" -eq "$num_pieces" ] && [ -f "$1" ];then peer_pool_stop;exec 5<&-;return 0;fi
		while [ "$pool_count" -lt 4 ] && [ "$pool_eof" = no ];do
			if ! read -r host port expected_id <&5;then pool_eof=yes;break;fi
			pool_serial=$((pool_serial+1));pool_dir=$work/downloads/$pool_serial
			mkdir "$pool_dir";printf '%s\n' "$pool_now" > "$pool_dir/since"
			peer_pool_launch "$pool_serial"
			pool_jobs="$pool_jobs $pool_serial:$pool_pid";peer_jobs="$peer_jobs $pool_pid"
			printf '%s\n' "$pool_pid" > "$pool_dir/pid";: > "$pool_dir/launched"
			pool_count=$((pool_count+1))
		done
		peer_pool_discover
		pool_busy=no
		for pool_job in $pool_jobs;do
			pool_id=${pool_job%%:*};pool_dir=$work/downloads/$pool_id
			if [ ! -f "$pool_dir/ready" ] || peer_pool_assign;then pool_busy=yes;fi
		done
		if [ "$pool_busy" = no ];then
			peer_pool_stop
			[ "$pool_eof" = no ] || peer_pool_pending || break
		fi
		sleep .1
	done
	exec 5<&-
	set -- "$work"/pieces/*
	[ "$#" -eq "$num_pieces" ] && [ -f "$1" ]
}
