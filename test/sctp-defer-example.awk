BEGIN{
    check(sctp_rx_init(s,4294967294,2,65536),"initialize across TSN wrap")
    s["next",0]=7
    check(sctp_rx_defer(s,0,4294967294),"defer post-reset stream")
    check(receive(s,0,0,0,3,187,1)==1&&s["used"]==1&&(("held",0) in s),"future SSN zero held despite old sequence")
    check(!sctp_rx_take(s,0,out)&&!(("begin",0,0) in s),"held message cannot deliver early")
    check(receive(s,4294967295,1,0,3,204,1)==1&&sctp_rx_take(s,1,out)==1&&out[1]==204,"unaffected stream delivers across gap")
    sack(s)
    check(be_get(reply,17,4)==4294967293&&be_get(reply,21,4)==65535&&be_get(reply,25,2)==1&&be_get(reply,29,2)==2&&be_get(reply,31,2)==3,"held receipt included in gap ACK and exact credit")
    check(receive(s,4294967294,0,7,3,170,1)==1&&s["cum"]==0,"late old DATA advances through held receipt")
    check(sctp_rx_release(s,0)==-1&&(("held",0) in s)&&s["used"]==2,"old payload must drain before release")
    check(sctp_rx_take(s,0,out)==1&&out[1]==170&&s["next",0]==8,"old generation delivered once")
    check(sctp_rx_release(s,0)==-1&&!(("begin",0,0) in s),"caller must apply new sequence before release")
    s["next",0]=0;count=999
    check(sctp_rx_release(s,0)==1&&count==999&&!(("held",0) in s)&&!(("defer",0) in s),"atomic release does not alter caller globals")
    sack(s);check(be_get(reply,21,4)==65535&&s["used"]==1,"publishing indexes does not free payload credit")
    check(sctp_rx_take(s,0,out)==1&&out[1]==187&&s["next",0]==1&&!s["used"],"new generation delivers after reset")
    sack(s);check(be_get(reply,21,4)==65536,"delivery restores exact wire credit")
    check(receive(s,0,0,0,3,187,1)==2&&!sctp_rx_take(s,0,out)&&!s["used"],"already acknowledged duplicate cannot redeliver")
    print "PASS: deferred DATA receipt, exact SACK credit, old/new generations, release checks and TSN wrap ("checks" checks)"
}
