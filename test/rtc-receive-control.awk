function sack_size(){return app_hex(out_hex[emitted],sack)}
BEGIN{
 init(1);channels[1]="open";channels["count"]=1;b[1]=43
 check(channel_mtu()==1200,"default control budget")
 for(j=1;j<=128;j++)user(99+2*j,1,j,3,53,b,1)
 check(sack_size()==540&&be_get(sack,25,2)==128,"default reports all128 gaps")
 check(channel_pmtu_path(1,508,1200,4096),"smaller path budget")
 user(101,1,1,3,53,b,1)
 check(sack_size()==508&&be_get(sack,25,2)==120&&!be_get(sack,27,2),"SACK clips gaps before duplicates")
 for(j=1;j<=120;j++)check(be_get(sack,29+4*(j-1),2)==2*j&&be_get(sack,31+4*(j-1),2)==2*j,"lowest gap ranges first")
 check((("seen",355) in rx)&&rx["used"]==128,"unreported high TSNs remain stored")
 for(j=1;j<=64;j++)check(app_notice("MESSAGE",1,53,b,0),"fill notice backpressure")
 user(100,1,0,3,53,b,1);before=emitted
 consume(1)
 check(emitted==before+1&&sack_size()==508&&be_get(sack,17,4)==101,"released receive credit also honors control budget")
 token=sctp_pmtu_probe(pmtu,1200,now)
 check(token&&sctp_pmtu_wire(pmtu,1,token,1265,1,now)&&sctp_pmtu_ack(pmtu,1,token,now),"larger size confirmed")
 user(101,1,1,3,53,b,1)
 check(sack_size()==540&&be_get(sack,25,2)==127&&be_get(sack,29+4*126+2,2)==254,"larger budget again reports retained high gaps")
 print "PASS: production SACK MTU clipping, ordered gaps, retained state, receive-credit updates and growth ("checks" checks)"
}
