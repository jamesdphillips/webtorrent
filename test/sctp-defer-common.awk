function check(ok,label){checks++;if(!ok){print "FAIL: deferred receive "label>"/dev/stderr";exit 1}}
function receive(s,tsn,sid,seq,flags,byte,size,    data,p,i,n){
    for(i=1;i<=size;i++)data[i]=byte
    n=sctp_data(p,5000,5001,102,tsn,sid,seq,53,data,size)
    p[14]=flags;sctp_checksum(p,n);check(sctp_valid(p,n,102),"actual DATA CRC")
    return sctp_rx_put(s,p,13,n)
}
function sack(s,    n){n=sctp_rx_sack(s,reply,5001,5000,101,1200);check(n&&sctp_valid(reply,n,101),"actual SACK CRC");return n}
