BEGIN {
    check(sctp_rx_init(s,0,1,16384),"16 KiB receive buffer")
    check(receive(s,15,0,0,1,15,1024)==1,"last fragment first")
    for (i=0; i<15; i++)
        check(receive(s,i,0,0,(i==0 ? 2 : 0),i,1024)==1,"large fragments")
    check(s["used"]==16384 && s["cum"]==15,"full buffer")
    n=sctp_rx_sack(s,r,5000,5000,1,1200)
    check(be_get(r,21,4)==0 && sctp_valid(r,n,1),"advertise full buffer")
    check(sctp_rx_take(s,0,out)==16384,"large reassembly")
    for (i=1; i<=16384; i++) check(out[i]==int((i-1)/1024),"large payload pattern")
    n=sctp_rx_sack(s,r,5000,5000,1,1200)
    check(be_get(r,21,4)==16384 && s["used"]==0,"reopen window after delivery")
    check(receive(s,15,0,0,1,15,1024)==2 && sctp_rx_take(s,0,out)==0,"large-message duplicate")
}
