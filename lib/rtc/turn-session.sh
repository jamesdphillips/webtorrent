. "$ICE_ROOT/turn-network.sh"
. "$ICE_ROOT/turn-helper.sh"
. "$ICE_ROOT/turn-credentials.sh"
. "$ICE_ROOT/turn-exchange.sh"
. "$ICE_ROOT/turn-follow.sh"
. "$ICE_ROOT/turn-data.sh"
turn_pump() { :; }
turn_client_init() {
	[ "$#" -eq 3 ]&&[ "$(wc -c <"$2")" -eq 28 ]||return 1
	turn_dir=$1;turn_credentials=$3;turn_guard_pid=;umask 077
	mkdir "$turn_dir" "$turn_dir/permissions" "$turn_dir/data"||return 1
	cp "$2" "$turn_dir/server"||return 1
 for text in username password;do
  [ -s "$turn_credentials/$text" ]&&dd if="$turn_credentials/$text" of="$turn_dir/$text" bs=1 count=764 2>/dev/null||return 1
  od -An -v -tu1 "$turn_dir/$text"|turn_awk -v credential=yes -f "$ICE_ROOT/turn-fields.awk"||return 1
 done
 turn_credentials=$turn_dir
	[ "$(wc -c <"$turn_credentials/username")" -le 508 ]&&[ "$(wc -c <"$turn_credentials/password")" -le 763 ]||return 1
	turn_keyhex= turn_nonce= turn_realm= turn_selection= turn_anonymous=0
	turn_data_in=0;turn_data_out=0
}
turn_lifetime_apply() {
	case $turn_lifetime in ''|*[!0-9]*) return 1;;esac
	if [ "$turn_lifetime" = 0 ];then rm -f "$turn_dir/allocated";return 1;fi
	[ "$turn_lifetime" -ge 1 ]&&[ "$turn_lifetime" -le 4294967295 ]||return 1
	now=$(transport_now "$udp_binary") || return 1
	turn_expires=$((turn_sent_at+turn_lifetime*1000));turn_refresh_due=$((turn_sent_at+turn_lifetime*500))
	[ "$turn_expires" -gt "$now" ]||return 1
	printf '%s %s\n' "$turn_expires" "$turn_refresh_due" >"$turn_dir/lifetime"
}
turn_allocate() {
	case $1 in 4) family=01;;6) family=02;;*) return 1;;esac
	rm -f "$turn_dir/df"||return 1;turn_df_offer=1
	turn_redirect_hops=0;: >"$turn_dir/redirect-history"||return 1
	while :;do
		printf '25 11000000\n23 %s000000\n13 00000258\n32802 776562746f7272656e742d636c69\n' "$family" >"$turn_dir/operation"||return 1
		[ "$turn_df_offer" = 0 ]||printf '26\n' >>"$turn_dir/operation"||return 1
		if turn_call 3 "$turn_dir/operation";then break;fi
		if [ "$turn_response_verified:$turn_status:$turn_unknown_df:$turn_df_offer" = yes:420:1:1 ];then turn_df_offer=0;continue;fi
		turn_follow||return 1
		turn_df_offer=1
	done
	turn_lifetime_apply||return 1
	: >"$turn_dir/allocated"||return 1
	if [ -z "$turn_relay" ]||[ -z "$turn_mapped" ]||[ "${turn_relay%%:*}" != "$1" ];then
		turn_refresh 0||:;return 1
	fi
	[ "$turn_df_offer" = 0 ]||udp_df "$turn_dir/server" "$turn_dir/df"||return 1
	printf '%s\n' "$turn_relay" >"$turn_dir/relay"&&printf '%s\n' "$turn_mapped" >"$turn_dir/mapped"&&: >"$turn_dir/allocated"
}
turn_refresh() {
	turn_alive||return 1
	case $1 in ''|*[!0-9]*) return 1;;esac
	[ "$1" -le 4294967295 ]||return 1
	printf '%s\n' "$1"|awk '{printf "13 %08x\n",$1}' >"$turn_dir/operation"||return 1
	requested_lifetime=$1
	if ! turn_call 4 "$turn_dir/operation";then
		[ "$requested_lifetime" = 0 ]&&[ "$turn_status" = 437 ];return
	fi
	if [ "$requested_lifetime" = 0 ];then [ "$turn_lifetime" = 0 ]||return 1;rm -f "$turn_dir/allocated";return;fi
	turn_lifetime_apply
}
