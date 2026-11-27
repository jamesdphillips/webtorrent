function check(ok,msg){tests++;if(!ok){print "FAIL:",msg >"/dev/stderr";exit 1}}
function save(s,    k){array_clear(before);for(k in s)before[k]=s[k]}
function same(s,    k,n){for(k in s){n++;if(!(k in before)||s[k]!=before[k])return 0}for(k in before)n--;return n==0}
function begin(size){token=sctp_pmtu_probe(s,size,t);check(token>0,"start");return token}
function accept(size,    id){id=begin(size);check(sctp_pmtu_wire(s,s["epoch"],id,size+65,1,t+1),"wire");check(sctp_pmtu_ack(s,s["epoch"],(codec?echo_token(id,size):id),t+2),"ack");t+=2}
function lose(size,    id){id=begin(size);check(sctp_pmtu_wire(s,s["epoch"],id,size+65,1,t+1),"lost packet was emitted");t+=16000;check(sctp_pmtu_tick(s,t)>=0,"expiry");return id}
function echo_token(id,size,    p,q,n,i){
	n=sctp_heartbeat(p,5000,5001,42,id,7,size)
	check(n==size&&sctp_valid(p,n,42)==(size>32?2:1),"padded probe CRC and size")
	n=sctp_frame(q,5001,5000,43,5,20)
	for(i=17;i<=32;i++)q[i]=p[i]
	sctp_checksum(q,n)
	check(n==32&&sctp_valid(q,n,43)==1,"peer echoes info without PAD")
	return be_get(q,21,8)
}
