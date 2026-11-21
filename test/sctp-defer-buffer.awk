BEGIN{
    check(sctp_rx_init(s,1,1,65536)&&sctp_rx_defer(s,0,0),"full message hold")
    for(i=1;i<=64;i++){
        flags=(i==1?2:0)+(i==64?1:0)
        check(receive(s,i,0,0,flags,i,1024)==1,"bounded held fragment")
    }
    check(s["cum"]==64&&s["used"]==65536&&!(("begin",0,0) in s)&&!sctp_rx_take(s,0,out),"all receipt acknowledged without early reassembly")
    sack(s);check(be_get(reply,17,4)==64&&be_get(reply,21,4)==0,"cumulative ACK includes held 64 KiB")
    check(receive(s,65,0,1,3,65,1)==0&&s["used"]==65536,"no overcommit beyond held capacity")
    check(sctp_rx_release(s,0)==64&&s["used"]==65536,"publish full held message without changing byte accounting")
    check(sctp_rx_take(s,0,out)==65536&&!s["used"],"one complete message delivered")
    for(i=1;i<=65536;i++)check(out[i]==int((i-1)/1024)+1,"every released byte exact")
    sack(s);check(be_get(reply,21,4)==65536,"full credit restored")
    check(sctp_rx_init(s,1,1,16)&&sctp_rx_defer(s,0,0),"unordered hold fixture")
    s["unordered"]=1
    check(receive(s,2,0,0,5,20,1)==1&&receive(s,1,0,0,6,10,1)==1&&!sctp_rx_take_unordered(s,0,out),"reversed unordered fragments stay hidden")
    check(sctp_rx_release(s,0)==2&&sctp_rx_take_unordered(s,0,out)==2&&out[1]==10&&out[2]==20&&!s["used"],"unordered release preserves message boundary")
    print "PASS: full-cache held fragments, every 64 KiB byte, exact credit and reversed unordered release ("checks" checks)"
}
