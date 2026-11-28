channel_rebind() {
 channel_identity "$root/channel-next"||return 1
 read -r channel_next_tag channel_next_first <"$root/channel-next.ids"||return 1
 channel_event rebind "$(transport_now "$udp_binary")" "$1" "$2" "$channel_next_tag" "$channel_next_first" "$3"||return 1
 case $(cat "$root/app.status") in ACCEPTED) ;;REJECTED) return 2;;*) return 1;;esac
 for channel_part in seed ids key;do mv "$root/channel-next.$channel_part" "$root/channel.$channel_part"||return 1;done
 channel_tag=$channel_next_tag;channel_first=$channel_next_first
 read -r channel_key <"$root/channel.key"||return 1
 printf '%s %s\n' "$2" "$3" >"$root/sctp.next"&&mv "$root/sctp.next" "$root/sctp"||return 1
 CHANNEL_LOCAL_PORT=$1;pmtu_bound=0
 rm -f "$root/channel.shutdown" "$root/channel-established" "$root/dtls-drained" "$root/pmtu.probe" "$root/pmtu.probe.confirmed"
}
