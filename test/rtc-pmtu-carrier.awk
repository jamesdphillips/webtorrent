function check(ok,msg){tests++;if(!ok){print "FAIL: "msg >"/dev/stderr";exit 1}}
# WebKit's SSL_read accepts a 2048-byte plaintext record. Keep generic SCTP's
# larger codec ceiling: carrier acceptance is a separate boundary.
function carrier_accept(n){return n<=2048}
function channel_emit(b,n,    i){
 check(carrier_accept(n),"probe exceeds receiver plaintext record")
 check(sctp_valid(b,n,9)>0,"emitted probe CRC")
 array_clear(probe);for(i=1;i<=n;i++)probe[i]=b[i]
 emitted++;largest=n
}
function ack_packet(    i,n){
 n=sctp_frame(ack,5001,5000,9,5,20)
 for(i=17;i<=32;i++)ack[i]=probe[i]
 sctp_checksum(ack,n);return n
}
function reject_old(    n){
 n=ack_packet();ack[32]=(ack[32]+1)%256;sctp_checksum(ack,n)
 check(sctp_valid(ack,n,9)==1&&!channel_pmtu_ack(ack,13,20),"different authenticated challenge ignored")
}
BEGIN{
 association["state"]="ESTABLISHED";association["source"]=5000;association["dest"]=5001;peer_tag=9
 n=sctp_heartbeat(b,5000,5001,9,1,1,2048)
 check(n==2048&&sctp_valid(b,n,9)==2&&carrier_accept(n),"exact-fit carrier record")
 n=sctp_heartbeat(b,5000,5001,9,1,1,2052)
 check(n==2052&&sctp_valid(b,n,9)==2&&!carrier_accept(n),"above-carrier SCTP packet remains valid")
 check(sctp_heartbeat(b,5000,5001,9,1,1,4096)==4096&&sctp_valid(b,4096,9)==2,"generic 4096 SCTP codec retained")
}
{
 epoch=$1;minimum=$2;base=$3;maximum=$4;overhead=$5;tcp=$6
 now+=1;check(sctp_send_init(tx,1,65536,now),"sender")
 check(channel_pmtu_path(epoch,minimum,base,maximum),"bind current route")
 if(tcp){
  check(sctp_pmtu_disable(pmtu,now),"TCP disables packet search")
  old=emitted;channel_pmtu_tick();check(emitted==old,"no TCP probe")
  check(channel_mtu()==2048,"TCP control budget")
  check(sctp_rx_init(rx,1,1,65536),"SACK receiver")
  rx["high"]=2000;for(i=1;i<=1000;i++)rx["seen",2*i]=1
  n=sctp_rx_sack(rx,b,5000,5001,9,channel_mtu())
  check(n==2048&&sctp_valid(b,n,9)==1&&carrier_accept(n),"full control packet fits carrier")
  next
 }
 loops=0
 while(pmtu["state"]!="SEARCH_COMPLETE"){
  check(++loops<20,"bounded discovery")
  channel_pmtu_tick();size=pmtu["target"];token=pmtu["pending"]
  check(token&&size>=minimum&&size<=maximum,"path-bounded challenge")
  ack_packet()
  check(!channel_pmtu_ack(ack,13,20),"ACK without local wire evidence ignored")
  check(!sctp_pmtu_wire(pmtu,epoch-1,token,size+37+overhead,1,now),"old path wire report ignored")
  check(!sctp_pmtu_wire(pmtu,epoch,token+1,size+37+overhead,1,now),"different probe wire report ignored")
  check(sctp_pmtu_wire(pmtu,epoch,token,size+37+overhead,1,now),"bind actual encrypted IP length")
  if(old_valid)check(!channel_pmtu_ack(old_ack,13,20),"previous path ACK ignored after new wire binding")
  reject_old();ack_packet()
  check(channel_pmtu_ack(ack,13,20),"authenticated challenge confirms growth")
  now++
 }
 check(largest==maximum&&pmtu["mtu"]==maximum,"discovery reaches effective ceiling")
 old=emitted;channel_pmtu_tick();check(emitted==old,"no attempt above carrier/path ceiling")
 for(i=1;i<=32;i++)old_ack[i]=ack[i];old_valid=1
}
END{print "PASS: real SCTP probes, receiver boundary, full control packet, growth and path/probe authentication ("tests" checks)"}
