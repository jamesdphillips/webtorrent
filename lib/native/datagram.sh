# Private UDP socket with framed sender addresses and native poll deadlines.
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
udp_open() {
	udp_dir=$1; udp_pid= udp_reader=;udp_generation=0
	[ "$#" -lt 3 ]||[ "$(wc -c < "$3")" -eq 28 ]||return 1
	udp_port=${3:+bind}
	case $2 in ''|*[!0-9]*|????????*) return 1 ;; esac
	[ "$2" -le 65535 ]||return 1
	mkdir -p "$udp_dir"||return 1
	if [ ! -x "$udp_binary" ]; then
		build_datagram "$udp_binary"||return 1
	fi
	mkfifo "$udp_dir/in" "$udp_dir/out"||return 1
	exec 7<>"$udp_dir/in"
	"$udp_binary" "${udp_port:-$2}" < "$udp_dir/in" > "$udp_dir/out" 3>&- 4<&- 7>&- 8<&- & udp_pid=$!
	[ "$#" -lt 3 ]||cat "$3" >&7
	exec 8<"$udp_dir/out"
	udp_receive||return 1
	[ ! -s "$udp_dir/body" ]||return 1
	cp "$udp_dir/from" "$udp_dir/local"
}
udp_close() {
	stop_children "$udp_reader" "$udp_pid"
	udp_reader= udp_pid=
	exec 7>&- 8<&-
}
udp_read() {
	dd bs=1 count="$1" <&8 > "$2" 2>/dev/null & udp_reader=$!
	wait "$udp_reader"||return 1
	udp_reader=
	[ "$(wc -c < "$2")" -eq "$1" ]
}
udp_receive() {
	while :;do
	udp_read 4 "$udp_dir/size"||return 1
	udp_size=$(od -An -v -tu1 "$udp_dir/size" | awk '{for(i=1;i<=NF;i++){n+=$i*p;p*=256}} BEGIN{p=1} END{print n+0}')
	[ "$udp_size" -ne 0 ]||return 2
	if [ "$udp_size" -ge 2147483648 ];then
		[ "$((4294967296-udp_size))" -ne "$udp_generation" ]||return 2
		continue
	fi
	[ "$udp_size" -ge 28 ]&&[ "$udp_size" -le 65563 ]||return 1
	udp_read "$udp_size" "$udp_dir/packet"||return 1
	udp_packet;return
	done
}
udp_packet() {
	udp_received=$(od -An -v -N28 -tu1 "$udp_dir/packet" | LC_ALL=C awk -v address="$udp_dir/from" '
		{for(i=1;i<=NF;i++)b[++n]=$i}
		END{
			if(n!=28)exit 1
			at=(b[2]==2?9:5);value=0
			for(i=3;i>=0;i--)value=value*256+b[at+i]
			printf "%.0f\n",value
			for(i=at;i<at+4;i++)b[i]=0
			for(i=1;i<=28;i++)printf "%c",b[i] > address
		}') || return 1
	dd if="$udp_dir/from" of="$udp_dir/packet" bs=28 count=1 conv=notrunc 2>/dev/null||return 1
	dd if="$udp_dir/packet" bs=1 skip=28 2>/dev/null > "$udp_dir/body"
}
udp_send() {
	[ "$(wc -c < "$1")" -eq 28 ]||return 1
	udp_size=$((28+$(wc -c < "$2")))
	[ "$udp_size" -le 65563 ]||return 1
	{ awk -v n="$udp_size" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}'
	  cat "$1" "$2"
	} >&7
}
udp_same_peer() {
	od -An -v -tu1 "$1" "$2" | awk '
		{for(i=1;i<=NF;i++) b[++n]=$i}
		END {
			if(n!=56 || b[2]!=b[30]) exit 1
			b[1]%=128;b[29]%=128
			for(i=1;i<=28;i++) {
				if(b[2]==2 && i>8) continue
				if(b[2]==30 && i>=5 && i<=8) continue
				if(b[i]!=b[i+28]) exit 1
			}
		}'
}
udp_timeout() {
	udp_generation=$((udp_generation%2147483647+1))
	awk -v n="$1" -v tag="$udp_generation" 'BEGIN {
		tag=4294967296-tag
		for(i=0;i<4;i++){printf "%c",tag%256;tag=int(tag/256)}
		if(n<0) n=4294967295
		for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}
	}' >&7
}
udp_df() {
 od -An -v -tu1 "$1" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{if(n!=28)exit 1;b[1]=b[1]%128+128;for(i=1;i<=28;i++)printf "%c",b[i]}' >"$2"
}
