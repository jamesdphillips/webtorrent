function check(ok,msg){checks++;if(!ok){print "FAIL: FORWARD watermark "msg >"/dev/stderr";exit 1}}
function prepare(mode,first,    i,t){
 check(mode?sctp_isend_init(s,first,65536,0):pr_send_init(s,first,65536,0),"sender")
 for(i=0;i<8;i++){
  t=2*i
  check(pr_send_queue(s,i,2,1,t)&&pr_send_start(s,i,1,t,0,i,0,1,0)>=0,"unfinished stream prefix")
  check(pr_send_expire(s,t+1)==1,"reserve skipped terminal")
 }
 check(s["count"]==16,"DATA plus virtual tails")
}
BEGIN{
 for(mode=0;mode<=1;mode++)for(wrap=0;wrap<=1;wrap++){
  first=(wrap?4294967281:0);prepare(mode,first)
  n=pr_send_emit(s,p,5001,5000,102,15,1200);old=be_get(p,17,4)
  check(n&&sctp_valid(p,n,102)&&old==(first+15)%4294967296,"large control announces every terminal, including TSN zero")
  due=s["due"];check(due>16&&pr_send_queue(s,8,2,due-14,16)&&pr_send_start(s,8,1,16,0,8,0,1,0)>=0,"later unfinished stream")
  check(pr_send_tick(s,due)==1,"real shared T3 re-arms FORWARD")
  future=(first+17)%4294967296
  n=pr_send_emit(s,p,5001,5000,102,due,20+(mode?8:4))
  check(n&&be_get(p,17,4)==(first+1)%4294967296,"smaller retry announces just one stream")
  check(pr_send_expire(s,due+2)==1,"later unannounced virtual tail")
  check(pr_send_ack_safe(s,old,g,0),"earlier larger FORWARD still authorizes its virtual terminal")
  check(!pr_send_ack_safe(s,future,g,0),"new never-announced terminal stays protected")
  n=sctp_sack(a,5000,5001,101,old,65536)
  check(sctp_send_packet(s,a,n,13,due+3)==2&&!s["failed"]&&s["count"]==2,"delayed larger ACK accepted after shrink")
  check(!pr_send_tsn_safe(s,future),"old ACK does not authorize a future terminal")
  n=pr_send_emit(s,p,5001,5000,102,due+4,20+(mode?8:4))
  check(n&&be_get(p,17,4)==future,"next prefix explicitly announces remaining tail")
  n=sctp_sack(a,5000,5001,101,old,65536)
  check(sctp_send_packet(s,a,n,13,due+5)==1&&s["count"]==2,"duplicate older ACK cannot erase later announcement")
  n=sctp_sack(a,5000,5001,101,future,65536)
  check(sctp_send_packet(s,a,n,13,due+6)==2&&!s["count"]&&!s["failed"],"final announced tail drains safely")
 }
 print "PASS: FORWARD/I-FORWARD delayed larger ACKs after MTU shrink, TSN-zero wrap and unannounced-tail safety ("checks" checks)"
}
