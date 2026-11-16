# One packet from od -An -v -tu1. Output remains private until HMAC verification.
{ for (i=1; i<=NF; i++) b[++n]=$i }
END {
    if (!stun_layout(b,n,a) || !stun_fingerprint(b,n,a) || !(8 in a) || be_get(b,1,2)!=1) exit 1
    name=""; at=a[6]
    if (!at || be_get(b,at+2,2)!=length(username)) exit 1
    for (i=at+4; i<at+4+be_get(b,at+2,2); i++) name=name sprintf("%c",b[i])
    if (name!=username) exit 1
    # This responder supports the ICE Binding subset, not arbitrary STUN usages.
    for (type in a) if (type<32768 && type!=6 && type!=8 && type!=36 && type!=37) exit 1
    if ((36 in a) && be_get(b,a[36]+2,2)!=4) exit 1
    if ((37 in a) && be_get(b,a[37]+2,2)!=0) exit 1
    if (phase=="auth") {
        for (i=a[8]+4; i<a[8]+24; i++) printf "%c",b[i] > expected
        close(expected)
        stun_hmac_input(b,n,a)
    } else {
        if (!stun_binding_reply(b,ip,port,r)) exit 1
        if (phase=="build") {
            a[8]=33; stun_hmac_input(r,64,a)
        } else if (phase=="seal") {
            k=0
            while ((getline line < mac_file)>0) {
                count=split(line,values)
                for (j=1; j<=count; j++) r[36+(++k)]=values[j]
            }
            close(mac_file)
            if (k!=20) exit 1
            be_put(r,61,xor32(crc32(r,56,3988292384,0),1398035790),4)
            for (i=1; i<=64; i++) printf "%c",r[i]
        } else exit 1
    }
}
