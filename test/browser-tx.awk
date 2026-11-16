# Persist one sender between polls; state and packet files are private test files.
BEGIN {
    while ((getline line < state_file)>0) {
        if (split(line,field)!=2) exit 1
        tx[field[1]]=field[2]+0
    }
    close(state_file)
    if (!("ack" in tx) && !sctp_tx_init(tx,1,65536,now)) exit 1
}
{ for (i=1; i<=NF; i++) raw[++count]=$i }
END {
    if (event=="tick") {
        action=sctp_tx_tick(tx,now)
        if (action<0) exit 1
        if (action==1) print "retry"
    } else {
        at=1; found=0
        while (at+3<=count) {
            n=raw[at]+256*raw[at+1]+65536*raw[at+2]+16777216*raw[at+3]
            if (n<16) exit 1
            if (at+3+n>count) break
            for (i=1; i<=n; i++) p[i]=raw[at+3+i]
            if (!sctp_valid(p,n,-1)) exit 1
            if (event=="track" && p[13]==0) {
                if (found++ || be_get(p,15,2)<17 || 12+int((be_get(p,15,2)+3)/4)*4!=n) exit 1
                if (!sctp_tx_start(tx,be_get(p,17,4),be_get(p,15,2)-16,now)) exit 1
                for (i=at; i<=at+3+n; i++) printf "%c",raw[i] > packet_file
                close(packet_file)
            }
            if (event=="sacks" && be_get(p,5,4)==16909060) {
                pos=13
                while (pos<=n) {
                    len=be_get(p,pos+2,2)
                    if (p[pos]==3) {
                        if (len<16 || len!=16+4*be_get(p,pos+12,2)+4*be_get(p,pos+14,2)) exit 1
                        if (be_get(p,pos+12,2)==0)
                            sctp_tx_ack(tx,be_get(p,pos+4,4),be_get(p,pos+8,4),now)
                    }
                    pos+=int((len+3)/4)*4
                }
            }
            at+=4+n
        }
        if (event=="track" && !found) exit 1
        if (event!="track" && event!="sacks") exit 1
    }
    for (key in tx) printf "%s %.17g\n",key,tx[key] > state_file
    close(state_file)
}
