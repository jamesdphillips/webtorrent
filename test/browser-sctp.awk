# One-shot cookie, channel OPEN/ACK, DATA, and reply checks for the browser.
{ for (i=1; i<=NF; i++) raw[++count]=$i }
END {
    at=1
    while (at+3<=count) {
        n=raw[at]+256*raw[at+1]+65536*raw[at+2]+16777216*raw[at+3]
        if (n<16) exit 1
        if (at+3+n>count) break
        for (i=1; i<=n; i++) p[i]=raw[at+3+i]
        if (!sctp_valid(p,n,-1)) exit 1
        size=sctp_cookie_echo(p,n,16909060,r)
        if (size) {
            peer_tag=be_get(p,17,4); peer_tsn=be_get(p,29,4)
            if (phase=="cookie") { dtls_emit(r,size); exit }
            if (phase=="ack" && !rx_ready) {
                if (!sctp_rx_init(rx,peer_tsn,64,65536)) exit 1
                rx_ready=1
            }
        }
        if (peer_tag && be_get(p,5,4)==16909060) {
            pos=13
            while (pos<=n) {
                len=be_get(p,pos+2,2)
                if (p[pos]==0 && len>=16 && p[pos+1]%4==3 && be_get(p,pos+12,4)==50) {
                    if (be_get(p,pos+4,4)!=peer_tsn || be_get(p,pos+10,2)!=0) exit 1
                    stream=be_get(p,pos+8,2)
                    for (i=1; i<=len-16; i++) message[i]=p[pos+15+i]
                    if (stream>=64 || !dcep_open(message,len-16,stream,0,fields)) exit 1
                    if (fields["label"]!="probe" || fields["protocol"]!="") exit 1
                    got_open=1
                    if (phase=="open") {
                        size=sctp_sack(r,5000,5000,peer_tag,peer_tsn,65536)
                        dtls_emit(r,size)
                        data[1]=2
                        size=sctp_data(r,5000,5000,peer_tag,1,stream,0,50,data,1)
                        dtls_emit(r,size); exit
                    }
                }
                if (phase=="data" && got_open && p[pos]==3 && len>=16 && be_get(p,pos+4,4)==1) {
                    data[1]=0; data[2]=255; data[3]=10; data[4]=13
                    size=sctp_data(r,5000,5000,peer_tag,2,stream,1,53,data,4)
                    dtls_emit(r,size); exit
                }
                if (phase=="ack" && p[pos]==0) {
                    if (!got_open || !rx_ready || sctp_rx_put(rx,p,pos,n)<0) exit 1
                    if (at>ack_after && be_get(p,pos+12,4)==53) ack_new=1
                    sid=be_get(p,pos+8,2)
                    while ((message_size=sctp_rx_take(rx,sid,received))>0) {
                        if (received["ppid"]==50) continue
                        if (received["ppid"]!=53 || sid!=stream || received["ssn"]!=1 || message_size!=reply_bytes) exit 1
                        for (i=1; i<=message_size; i++) {
                            expected=(reply_bytes==4) ? ((i==1) ? 255 : ((i==3) ? 13 : ((i==4) ? 10 : 0))) : (i-1)%256
                            if (received[i]!=expected) exit 1
                        }
                        complete=1
                    }
                    if (message_size<0) exit 1
                }
                pos+=int((len+3)/4)*4
            }
        }
        last_end=at+3+n; at+=4+n
    }
    if (phase=="ack") {
        if (ack_new) {
            size=sctp_rx_sack(rx,r,5000,5000,peer_tag,1200)
            if (!size) exit 1
            dtls_emit(r,size)
        }
        if (complete) { print reply_bytes > complete_file; close(complete_file) }
        print last_end+0 > offset_file; close(offset_file)
    }
}
