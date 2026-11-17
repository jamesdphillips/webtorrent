function peer(host,port,id) {
    if (host!~/^[A-Za-z0-9][A-Za-z0-9.:-]*$/ || length(host)>255 || port<1 || port>65535)
        b_fail("invalid peer endpoint")
    print host,port,(id=="" ? "-" : id)
}
END {
    root=b_parse(0)
    if (b_type[root]!="d" || b_pos!=b_size+1) b_fail("invalid tracker response")
    if (b_field[root,"failure reason"]) b_fail("tracker rejected announce")
    if (!b_uint(b_field[root,"interval"])) b_fail("invalid announce interval")
    peers=b_field[root,"peers"]
    if (b_type[peers]=="s") {
        if (b_length[peers]%6) b_fail("invalid compact peers")
        for (i=0;i<b_length[peers];i+=6) {
            at=b_at[peers]+i
            host=b_bytes[at] "." b_bytes[at+1] "." b_bytes[at+2] "." b_bytes[at+3]
            peer(host,b_bytes[at+4]*256+b_bytes[at+5],"")
        }
    } else if (b_type[peers]=="l") {
        for (i=1;i<=b_count[peers];i++) {
            node=b_item[peers,i]
            if (b_type[node]!="d") b_fail("invalid peer list")
            host=b_field[node,"ip"]; id_node=b_field[node,"peer id"]; id=""
            if (b_type[host]!="s") b_fail("invalid peer host")
            if (id_node) {
                if (b_type[id_node]!="s" || b_length[id_node]!=20) b_fail("invalid peer ID")
                for (j=0;j<20;j++) id=id sprintf("%02x",b_bytes[b_at[id_node]+j])
            }
            peer(b_text(host),b_uint(b_field[node,"port"]),id)
        }
    } else b_fail("missing peers")
    if (interval_file!="") printf "%.0f\n",b_uint(b_field[root,"interval"]) > interval_file
}
