turn_base_record() {
    read -r relay_endpoint <"$turn_dir/relay" || return 1
    read -r mapped_endpoint <"$turn_dir/mapped" || return 1
    cp "$turn_dir/relay" "$base/endpoint" || return 1
    record_foundation=$(printf '%s %s\n' "$host" "$server_endpoint" | shasum -a 256 | cut -c1-24) || return 1
    printf '%s\n%s\n' "$relay_endpoint" "$mapped_endpoint" | awk -F: -v priority="$((preference*256+255))" -v foundation="T$record_foundation" '
    function byte(hex,at){return (index("0123456789abcdef",substr(hex,at,1))-1)*16+index("0123456789abcdef",substr(hex,at+1,1))-1}
    function address(family,hex,    i,out){
        if(family==4)for(i=1;i<=8;i+=2)out=out (i>1?".":"") byte(hex,i)
        else for(i=1;i<=32;i+=4)out=out (i>1?":":"") substr(hex,i,4)
        return out
    }
    NF!=4{exit 1}
    NR==1{relay_address=address($1,$2);relay_port=$3;next}
    NR==2{print "candidate:" foundation " 1 udp " priority " " relay_address " " relay_port " typ relay raddr " address($1,$2) " rport " $3}
    ' >"$base/host/candidate"
}
