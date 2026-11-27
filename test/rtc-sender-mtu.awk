BEGIN{
 for(mode=0;mode<=1;mode++){
  init(mode);queue(0,2048,256);drop=1
  check(app_pump()==2,"old full-size fragments")
  acknowledge();old=trace[1,"hex"];flight=tx["flight"];cwnd=tx["cwnd"];next_tsn=tx["next"]
  $0="data-mtu 0 300";check(app_command()&&tx["payload"]==272-4*mode,"reactor command sets aligned DATA budget")
  check(tx["flight"]==flight&&tx["cwnd"]==cwnd&&tx["next"]==next_tsn,"MTU update preserves flight, congestion credit and TSNs")
  now=tx["due"];check(pr_send_tick(tx,now)==1,"retry deadline after shrink")
  check(app_pump()==1&&trace[3,"hex"]==old,"old TSN retries exact oversized bytes")
  acknowledge();check(!aq["count"],"old message retired")
  queue(0,4097,256);first=emitted+1;drain()
  for(j=first;j<=emitted;j++)check(length(trace[j,"hex"])/2<=300,"new fragments fit reduced budget")
  check((mode?sctp_irx_take(peer,0,0,b):sctp_rx_take(peer,0,b))==2048,"old message reassembled")
  check((mode?sctp_irx_take(peer,0,0,b):sctp_rx_take(peer,0,b))==4097,"new fragments reassembled")
  for(j=1;j<=4097;j++)check(b[j]==j%256,"exact resized payload")
  for(j=0;j<6;j++){
   budget=(j==0?0:j==1?35:j==2?37:j==3?4097:j==4?300.5:"bad")
   check(!sctp_send_mtu(tx,budget)&&tx["payload"]==272-4*mode,"invalid budget is atomic")
  }
  check(sctp_send_mtu(tx,36)&&tx["payload"]==8-4*mode,"minimum SCTP packet budget")
  check(sctp_send_mtu(tx,4096)&&tx["payload"]==1024,"large budget retains bounded implementation maximum")
 }
 init(1);queue(0,1024,128);queue(1,1024,1024)
 tx["window"]=0;tx["advertised"]=1
 check(!app_pump()&&wq["count"]==2,"cached scheduler heads await credit")
 check(sctp_send_mtu(tx,300),"shrink while heads are cached")
 tx["window"]=tx["advertised"]=131072;drain()
 for(j=1;j<=emitted;j++)check(length(trace[j,"hex"])/2<=300,"cached scheduler service recomputed before allocation")
 for(sid=0;sid<2;sid++)check(sctp_irx_take(peer,sid,0,b)==1024,"resized weighted streams both complete")
 print "PASS: MTU shrink preserves immutable retries; new DATA and I-DATA fit budget ("checks" checks)"
}
