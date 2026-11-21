BEGIN{
    check(sctp_rx_init(s,99,2,8),"initialize bounded cache")
    s["unordered"]=1
    check(receive(s,99,0,0,7,10,4)==1&&s["u-head",0]==99,"old unordered beginning indexed")
    check(sctp_rx_defer(s,0,99)&&sctp_rx_defer(s,0,99)&&!sctp_rx_defer(s,0,100),"defer boundary is idempotent and immutable")
    check(receive(s,101,0,0,7,20,4)==1&&s["u-head",0]==99&&s["used"]==8,"held unordered beginning not published")
    sack(s);check(be_get(reply,21,4)==0,"full held cache advertises no credit")
    check(receive(s,100,1,0,3,30,4)==1&&!(("held",101) in s)&&!(("seen",101) in s)&&s["u-head",0]==99,"lower gap reclaims held DATA without corrupting old unordered list")
    check(sctp_rx_take_unordered(s,0,out)==4&&out[1]==10,"old unordered message survives reneging")
    check(sctp_rx_take(s,1,out)==4&&out[1]==30&&sctp_rx_release(s,0)==0&&!s["used"],"evicted hold leaves no payload or index remnants")
    check(sctp_rx_init(s,1,2,32)&&sctp_rx_defer(s,0,0)&&sctp_rx_defer(s,1,0),"independent stream holds")
    check(receive(s,1,0,0,3,10,1)==1&&receive(s,2,1,0,3,20,1)==1,"both streams held")
    check(sctp_rx_release(s,0)==1&&sctp_rx_take(s,0,out)==1&&out[1]==10&&(("held",2) in s),"release only selected stream")
    check(sctp_rx_release(s,1)==1&&sctp_rx_take(s,1,out)==1&&out[1]==20&&!s["used"],"second stream release")
    check(sctp_rx_init(s,1,1,16)&&sctp_rx_defer(s,0,0),"conflicting held message fixture")
    check(receive(s,1,0,0,3,10,1)==1&&receive(s,2,0,0,3,20,1)==1,"store unindexed conflicting beginnings")
    check(sctp_rx_release(s,0)==-1&&!(("begin",0,0) in s)&&(("held",1) in s)&&(("held",2) in s)&&s["used"]==2,"conflict leaves all indexes and credit unchanged")
    check(!sctp_rx_defer(s,1,0)&&!sctp_rx_defer(s,0,-1)&&!sctp_rx_defer(s,0,4294967296)&&sctp_rx_release(s,1)==-1,"stream and boundary validation")
    check(sctp_rx_init(s,1,1,16),"default ordered compatibility")
    s["next",0]=1
    check(receive(s,1,0,0,3,10,1)==-1&&!s["used"]&&!(("held",1) in s),"old sequence still rejected without defer")
    print "PASS: deferred unordered indexing, gap reneging, independent streams, atomic conflicts and default behavior ("checks" checks)"
}
