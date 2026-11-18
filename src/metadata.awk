END {
    if(b_bytes[1]!=20 || b_size<3) b_fail("invalid extended message")
    extension=b_bytes[2]
    if(extension!=0 && extension!=1) { print "ignore"; exit }
    b_pos=3; root=b_parse(0)
    if(b_type[root]!="d") b_fail("invalid extension dictionary")
    if(extension==0) {
        if(b_pos!=b_size+1) b_fail("trailing extension handshake data")
        m=b_field[root,"m"]; node=b_field[m,"ut_metadata"]
        id=(node ? b_uint(node) : old_id+0)
        if(id>255) b_fail("invalid metadata extension ID")
        node=b_field[root,"metadata_size"]
        size=(node ? b_uint(node) : old_size+0)
        if(size>16777216) b_fail("metadata exceeds size limit")
        printf "hello %.0f %.0f\n",id,size
        exit
    }
    kind=b_uint(b_field[root,"msg_type"])
    if(kind>2) { print "ignore"; exit }
    part=b_uint(b_field[root,"piece"])
    if(kind!=1) {
        if(b_pos!=b_size+1) b_fail("unexpected metadata payload")
        printf "%s %.0f\n",(kind==0 ? "request" : "reject"),part
        exit
    }
    size=b_uint(b_field[root,"total_size"])
    if(!size || size>16777216 || (old_size && size!=old_size)) b_fail("invalid metadata size")
    if(part!=wanted || part*16384>=size) b_fail("unexpected metadata part")
    length_left=size-part*16384
    if(length_left>16384) length_left=16384
    if(b_size-b_pos+1!=length_left) b_fail("wrong metadata block length")
    for(i=b_pos;i<=b_size;i++) printf "%c",b_bytes[i] > block_file
    close(block_file)
    printf "data %.0f\n",size
}
