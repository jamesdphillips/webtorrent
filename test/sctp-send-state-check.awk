function check(ok,label){checks++;if(!ok){print "FAIL: send state "label>"/dev/stderr";exit 1}}
function clear(a,    key){for(key in a)delete a[key]}
function snapshot(    key){clear(before);for(key in s)before[key]=s[key]}
function same(    key,n,m){for(key in s){n++;if(!(key in before)||s[key]!=before[key])return 0}for(key in before)m++;return n==m}
function init(first,window){clear(g);return sctp_send_init(s,first,window,0)}
BEGIN{
    check(init(10,65536),"initialize")
    for(i=0;i<4;i++)check(sctp_send_start(s,1024,0,0)==i,"initial four slots")
    check(s["flight"]==4160&&s["window"]==61440&&sctp_send_start(s,1,0,0)==-1,"congestion and payload credit")
    g[1,"start"]=2;g[1,"end"]=3
    check(sctp_send_ack(s,9,63488,g,1,100)==1&&s["flight"]==2080&&s["count"]==4&&s["window"]==61440,"gap credit retains slots")
    check(s["cwnd"]==5200&&s[0,"miss"]==1,"full-window slow start")
    for(i=1;i<=5;i++)check(sctp_send_ack(s,9,63488,g,1,100+i)==1&&s[0,"miss"]==1&&!s["fast-events"]&&s["cwnd"]==5200,"duplicate SACK not a new miss")
    g[1,"start"]=3
    check(sctp_send_ack(s,9,64512,g,1,110)==1&&s["flight"]==3120&&s[1,"miss"]==1&&s["window"]==61440,"reneged gap restores outstanding bytes")
    check(sctp_send_ack(s,9,64512,g,1,111)==1&&s[1,"miss"]==1,"same reneging report counted once")
    snapshot();g[1,"start"]=4;g[1,"end"]=3
    check(!sctp_send_ack(s,9,65536,g,1,112)&&same(),"bad gap is atomic")
    clear(g);g[1,"start"]=2;g[1,"end"]=3;g[2,"start"]=3;g[2,"end"]=4
    check(!sctp_send_ack(s,9,65536,g,2,112)&&same(),"overlap is atomic")
    clear(g);check(!sctp_send_ack(s,8,65536,g,0,112)&&same(),"stale cumulative ACK is atomic")
    check(sctp_send_ack(s,13,65536,g,0,120)==2&&!s["count"]&&!s["flight"]&&s["freed"]==4,"cumulative release")
    check(init(4294967290,65536),"wrap session")
    for(i=0;i<130;i++){
        id=sctp_send_start(s,1,i*2,0);check(id==i%64,"slot ring reuse")
        tsn=s[id,"tsn"];check(sctp_send_ack(s,tsn,65536,g,0,i*2+1)==2,"wrapped ACK")
    }
    count=0;for(key in s)if(split(key,parts,SUBSEP)==2&&parts[1]~/^[0-9]+$/)count++
    check(!count&&!s["count"]&&!s["flight"]&&s["cwnd"]==4160,"retired chunk keys and no application-limited growth")
    check(init(0,65536),"capacity session")
    for(i=0;i<64;i++)check(sctp_send_start(s,1,0,0)==i,"64-slot bound")
    check(sctp_send_start(s,1,0,0)==-1&&s["peak"]==64,"bound independent of cwnd and receive credit")
    snapshot();check(sctp_send_start(s,0,0,0)==-1&&same(),"invalid payload is atomic")
    check(sctp_send_ack(s,64,65536,g,0,1)==-2&&s["failed"]&&s["count"]==64,"unsent cumulative ACK requires abort")
    check(init(10,65536)&&sctp_send_start(s,1,0,0)==0,"future gap session")
    g[1,"start"]=2;g[1,"end"]=2
    check(sctp_send_ack(s,9,65536,g,1,1)==-2&&s["violation"]=="unsent","unsent gap requires abort")
    print "PASS: SCTP gap credit, reneging, duplicate HTNA, atomic rejection, wrap, slot bounds and unsent ACK abort ("checks" checks)"
}
