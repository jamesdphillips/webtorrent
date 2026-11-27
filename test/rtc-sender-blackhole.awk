function mtu_learn(    n,i){
 check(channel_pmtu_path(1,508,1200,1200),"path starts conservatively")
 channel_pmtu_tick()
 check(sctp_pmtu_wire(pmtu,1,pmtu["pending"],1265,1,now),"mapped DF probe report")
 n=sctp_frame(a,5000,5001,102,5,20)
 for(i=17;i<=32;i++)a[i]=mtu_probe[i]
 sctp_checksum(a,n)
 check(channel_pmtu_ack(a,13,20)&&pmtu["mtu"]==1200,"learn initial path")
}
function timeout(    before){
 before=tx["timeouts"]+0;now=tx["due"];check(now>0,"real T3 armed")
 app_tick();check(tx["timeouts"]==before+1,"DATA timer expires")
 app_pump()
}
function lose(n){while(n--){drop=emitted+1;timeout()}}
BEGIN{
 for(mode=0;mode<=1;mode++){
  init(mode);mtu_learn();queue(0,2048,256);drop=2
  check(app_pump()==2,"emit two original DATA chunks")
  old=trace[2,"hex"];first=emitted
  for(turn=1;turn<=2;turn++){
   drop=emitted+1;timeout()
   check(pmtu["state"]=="SEARCH_COMPLETE"&&pmtu["mtu"]==1200,"two timeouts alone do not lower budget")
   check(trace[emitted,"hex"]==old,"large lost TSN retains exact bytes")
  }
  drop=emitted+2;timeout()
  check(pmtu["state"]=="BASE"&&pmtu["mtu"]==508&&!pmtu["mtu-wire"],"third T3 restarts discovery at minimum budget")
  check(tx["errors"]==3&&tx["timeouts"]==3,"ordinary DATA failure accounting retained")
  check(trace[emitted,"hex"]==old,"blackhole restart leaves outstanding retransmission immutable")
  drop=0;now=tx["due"];app_tick();app_pump();acknowledge();drain()
  check((mode?sctp_irx_take(peer,0,0,b):sctp_rx_take(peer,0,b))==2048,"old message recovers when fragmentation is available")
  queue(0,4097,256);first=emitted+1;drain()
  for(j=first;j<=emitted;j++)check(length(trace[j,"hex"])/2<=508,"new DATA stays below lowered budget")
  check((mode?sctp_irx_take(peer,0,0,b):sctp_rx_take(peer,0,b))==4097,"smaller fragments reassemble")
  for(j=1;j<=4097;j++)check(b[j]==j%256,"exact payload after fallback")
  init(mode);mtu_learn();queue(0,8192,256);drop=2;app_pump();lose(1)
  drop=0;timeout();acknowledge()
  drop=emitted+1;app_pump();now++;app_tick()
  check(tx["count"]>0,"new DATA remains outstanding across ACK progress")
  lose(2);check(pmtu["state"]=="SEARCH_COMPLETE","cumulative ACK progress resets loss evidence")
  lose(1);check(pmtu["state"]=="BASE","three subsequent expiries restart discovery")
  init(mode);mtu_learn();queue(0,2048,256);drop=2;app_pump()
  n=sctp_frame(a,5000,5001,101,3,16);be_put(a,17,9,4);sctp_checksum(a,n)
  check(app_sack(a,n,13)>0&&!tx["advertised"],"peer advertises zero window")
  lose(3);check(pmtu["state"]=="SEARCH_COMPLETE","zero-window stall does not diagnose a blackhole")
  init(mode);mtu_learn();queue(0,2048,256);drop=2;app_pump()
  check(sctp_pmtu_disable(pmtu,now),"mapping failure disables probes")
  lose(3);check(pmtu["state"]=="DISABLED"&&!pmtu["pending"],"DATA losses cannot re-enable disabled probing")
 }
 print "PASS: production DATA T3 blackhole trigger, immutable retries, smaller new fragments and exact recovery ("checks" checks)"
}
