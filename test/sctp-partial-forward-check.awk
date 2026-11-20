function check(ok,label){checks++;if(!ok){print "FAIL: partial FORWARD "label>"/dev/stderr";exit 1}}
BEGIN{
    check(pr_send_init(s,0,65536,0),"initialize mixed stream list")
    for(i=0;i<3;i++){
        check(pr_send_queue(s,i,2,1,0),"queue mixed modes")
        check(pr_send_start(s,i,1,0,0,(i==2?1:0),(i==0?65535:0),i<2,1)==i,"assign stream sequence")
    }
    check(pr_send_expire(s,1)==3&&!pr_send_emit(s,p,5001,5000,102,1,20),"ordered stream pair must fit")
    n=pr_send_emit(s,p,5001,5000,102,1,24)
    check(n==24&&sctp_valid(p,n,102)&&be_get(p,17,4)==2&&be_get(p,21,2)==0&&be_get(p,23,2)==0,"highest wrapped SSN, unordered stream excluded")
    check(sctp_send_ack(s,2,65536,g,0,2)==2,"mixed skip ACK")
    for(i=0;i<3;i++)check(pr_send_close(s,i),"close mixed messages")
    check(pr_send_init(s,0,65536,0),"budgeted full stream list");s["cwnd"]=65536
    for(i=0;i<64;i++)check(pr_send_queue(s,i,2,1,0)&&pr_send_start(s,i,1,0,0,i,0,1,1)==i,"bounded message/slot fill")
    check(pr_send_expire(s,1)==64&&!s["flight"],"all streams abandoned")
    for(i=0;i<64;i++){
        now=1+2*i;n=pr_send_emit(s,p,5001,5000,102,now,24)
        check(n==24&&be_get(p,17,4)==i&&be_get(p,21,2)==i,"FORWARD point clips to one-entry packet budget")
        check(sctp_send_ack(s,i,65536,g,0,now+1)==2&&pr_send_close(s,i),"clipped prefix ACK exposes next stream")
    }
    check(!s["count"]&&!s["messages"]&&!s["due"]&&s["peak"]==64,"all clipped controls drain bounded storage")
    check(pr_send_init(s,0,65536,0)&&pr_send_queue(s,0,2,1,0)&&pr_send_queue(s,1,0,0,0),"shared DATA/control timer")
    check(pr_send_start(s,0,1,0,0,0,0,1,1)==0&&pr_send_start(s,1,1,0,0,0,1,1,1)==1,"assign expiring plus live DATA")
    check(pr_send_expire(s,1)==1&&pr_send_emit(s,p,5001,5000,102,1,1200)==24&&s["due"]==1000,"control preserves existing DATA deadline")
    check(pr_send_tick(s,1000)==1&&s["errors"]==1&&s["timeouts"]==1,"one T3 event counts once")
    check(pr_send_emit(s,p,5001,5000,102,1000,1200)==24&&pr_send_retry(s,1,1000)==1&&s["due"]==3000,"control and DATA retries share backed-off deadline")
    check(sctp_send_ack(s,1,65536,g,0,1001)==2&&pr_send_close(s,0)&&pr_send_close(s,1)&&!s["due"],"mixed timer drains")
    check(pr_send_init(s,0,65536,0)&&pr_send_queue(s,0,2,10,0),"duplicate marker ACK case")
    check(pr_send_start(s,0,1,0,0,0,0,1,0)==0&&sctp_send_ack(s,0,65536,g,0,1)==2&&pr_send_expire(s,10)==1,"pending unsent terminal")
    n=sctp_sack(p,5000,5001,101,0,65536);be_put(p,27,1,2);be_put(p,29,1,4);be_put(p,15,20,2);sctp_checksum(p,32)
    check(sctp_valid(p,32,101)&&sctp_send_packet(s,p,32,13,11)==-2&&s["failed"],"unsent terminal duplicate TSN requires abort")
    print "PASS: FORWARD stream packing, SSN wrap, budgeted prefixes, shared T3 and premature duplicate-marker ACK ("checks" checks)"
}
