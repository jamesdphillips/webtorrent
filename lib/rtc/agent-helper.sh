ice_event() {
	rm -f "$root/ready"
	printf '%s\n' "$*" >&5
	attempts=0
	until [ -s "$root/ready" ];do
		attempts=$((attempts+1));[ "$attempts" -lt 500 ] || return 1
		kill -0 "$agent" || return 1
		sleep .01
	done
	read -r event token payload < "$root/output"
}
ice_hex_file() {
	od -An -v -tx1 "$1" | tr -d ' \n'
}
ice_write_hex() {
	awk -v hex="$1" 'BEGIN{
		for(i=1;i<=length(hex);i+=2){
			n=(index("0123456789abcdef",substr(hex,i,1))-1)*16+index("0123456789abcdef",substr(hex,i+1,1))-1
			printf "%c",n
		}
	}'
}
ice_route() {
	printf '%s\n' "$1" | awk -F: '
	function byte(hex,at){return (index("0123456789abcdef",substr(hex,at,1))-1)*16+index("0123456789abcdef",substr(hex,at+1,1))-1}
	{
		if($1==4){for(i=1;i<=8;i+=2)printf "%s%d",(i==1?"":"."),byte($2,i)}
		else{for(i=1;i<=32;i+=4)printf "%s%s",(i==1?"":":"),substr($2,i,4);if($4!=0)printf "%%%s",$4}
		print " " $3
	}' > "$root/route"
	read -r route_host route_port < "$root/route"
	"$udp_binary" resolve "$route_host" "$route_port" > "$2"
}
