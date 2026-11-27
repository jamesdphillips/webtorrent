BEGIN{
 for(mode=0;mode<=1;mode++){
  init(mode)
  check(channel_pmtu_path(1,300,1200,4096),"path starts conservatively")
  channel_pmtu_tick()
  check(sctp_pmtu_wire(pmtu,1,pmtu["pending"],1265,1,now),"measured probe")
  n=sctp_frame(reply,5000,5001,peer_tag,5,20)
  for(j=17;j<=32;j++)reply[j]=mtu_probe[j]
  check(channel_pmtu_ack(reply,13,20)&&pmtu["mtu"]==1200&&tx["payload"]==1024,"confirmed larger budget")
  $0="pmtu-off 0 extra"
  check(!app_command()&&pmtu["state"]=="SEARCHING"&&tx["payload"]==1024,"malformed disable is atomic")
  queue(0,4097,256);tx["window"]=0;tx["advertised"]=1
  check(!app_pump()&&aq["unsent"]==1&&(!mode||wq["count"]==1),"application head cached at larger size")
  $0="pmtu-off 0"
  check(app_command()&&pmtu["state"]=="DISABLED","disable command accepted")
  check(tx["payload"]==272-4*mode,"disable shrinks sender before any tick or application pump")
  tx["window"]=tx["advertised"]=131072;first=emitted+1;drain()
  for(j=first;j<=emitted;j++)check(length(trace[j,"hex"])/2<=300,"immediate application service fits conservative budget")
  check((mode?sctp_irx_take(peer,0,0,b):sctp_rx_take(peer,0,b))==4097,"disabled path still delivers full message")
  for(j=1;j<=4097;j++)check(b[j]==j%256,"disabled path preserves binary payload")
  previous=emitted;app_tick()
  check(emitted==previous,"disabled search emits no new probe")
 }
 print "PASS: MTU disable immediately resizes cached DATA/I-DATA service before the next tick ("checks" checks)"
}
