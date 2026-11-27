function check(ok,msg){tests++;if(!ok){print "FAIL: "msg >"/dev/stderr";exit 1}}
function channel_emit(b,n,    i){check(sctp_valid(b,n,9),"probe CRC");array_clear(probe);for(i=1;i<=n;i++)probe[i]=b[i];emitted++}
function acknowledge(    i,n){n=sctp_frame(ack,5001,5000,9,5,20);for(i=17;i<=32;i++)ack[i]=probe[i];sctp_checksum(ack,n);return channel_pmtu_ack(ack,13,20)}
BEGIN{
 association["state"]="ESTABLISHED";association["source"]=5000;association["dest"]=5001;peer_tag=9
 now=0;check(sctp_send_init(tx,1,65536,now),"sender");tx["errors"]=3;hb["serial"]=11
 check(channel_pmtu_path(1,36,1200,4096),"new path");channel_pmtu_tick()
 check(pmtu["pending"]==1&&emitted==1&&pmtu["target"]==1200&&probe[33]==132,"padded challenge")
 check(!acknowledge()&&pmtu["pending"]==1,"ACK before DF wire report ignored")
 check(sctp_pmtu_wire(pmtu,1,1,1265,1,now),"full IP size report")
 check(acknowledge()&&pmtu["mtu"]==1200&&tx["payload"]==1024,"wire-bound ACK raises DATA budget")
 check(tx["errors"]==3,"probe success does not mask DATA failures")
 channel_pmtu_tick();check(pmtu["pending"]==2&&pmtu["target"]==1500&&hb["serial"]==13,"growth has fresh shared heartbeat serial")
 oldnonce=pmtu["nonce"];check(channel_pmtu_path(2,36,1000,2000),"path switch")
 check(!acknowledge()&&!pmtu["pending"],"old path challenge invalidated")
 for(i=1;i<=3;i++){
  channel_pmtu_tick();check(pmtu["pending"]>0,"base attempt")
  now=pmtu["due"]
 }
 channel_pmtu_tick();check(pmtu["state"]=="ERROR"&&pmtu["target"]==36&&tx["payload"]==8,"base failures lower new DATA size")
 check(tx["errors"]==3,"probe losses never charge association errors")
 print "PASS: runtime PMTU challenge, wire report, ACK, growth, path invalidation and loss isolation ("tests" checks)"
}
