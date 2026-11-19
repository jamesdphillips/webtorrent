function us_check(ok,text){if(!ok){print "webtorrent: uTP " text > "/dev/stderr";exit 1}}
function us_save(a,prefix,    key,name){
	for(key in a){
		name=key;gsub(SUBSEP,":",name)
		if(key=="phase")print prefix,name,a[key] > saved
		else printf "%s %s %.17g\n",prefix,name,a[key] > saved
	}
}
function us_emit(type,seq,body,size,    n,i){
	us_check(r["capacity"]?utp_rx_header(r,s,h,type,now*1000):utp_header(s,h,type,now*1000),"header")
	if(seq>=0)h["seq"]=seq
	n=utp_encode(h,body,size,o);us_check(n,"encode")
	for(i=1;i<=n;i++)printf "%c",o[i] > (dir "/send")
	close(dir "/send")
}
function us_ack(    old,limited,i,seq,bound,lag,arrival){
	old=t["ack"];limited=t["used"]>=g["window"] && g["window"]<=t["window"]
	lag=(now*1000%4294967296-receipt+4294967296)%4294967296
	if(lag>2147483648)lag=0
	arrival=now-int(lag/1000)
	if(!utp_tx_ack(t,h,p,now,arrival))return
	if(!t["window"])s["probe_at"]=now+15000;else delete s["probe_at"]
	bound=t["ack_rtt"];if(bound<0)bound="";else if(bound>60000)bound=60000
	us_check(utp_cc_ack(g,h["delay"],t["acked"],limited,now,bound),"delay feedback")
	for(i=1;i<=utp_delta(t["ack"],old);i++){
		seq=(old+i)%65536;print seq > (dir "/release")
	}
	close(dir "/release")
}
function us_queue(    size,seq,i,path,space){
	if(!r["capacity"] || ("fin" in t) || !n)return
	if(t["next"]!=s["next"] || ("fast" in t))return
	seq=(t["ack"]+1)%65536
	if(("sent",seq) in t && now>=t["due",seq])return
	size=utp_cc_size(g);if(size>n)size=n
	space=utp_cc_window(g,t["flight"],now,us_rtt())-t["flight"]
	if(size>space)size=space
	space=t["window"]-t["flight"];if(size>space)size=space
	if(size<=0)return
	seq=utp_tx_queue(t,0,size);if(seq<0)return
	path=dir "/payload-" seq
	for(i=1;i<=size;i++)print p[i] > path
	close(path)
	printf "%s","" > (dir "/remaining")
	for(i=size+1;i<=n;i++)printf "%c",p[i] > (dir "/remaining")
	close(dir "/remaining");print size > (dir "/queued");close(dir "/queued")
	s["active"]=now
}
function us_rtt(    rtt){
	rtt=(t["srtt"]?t["srtt"]:1000)
	return rtt>60000?60000:rtt
}
function us_credit(){
	if(t["window"] || !t["capacity"])return t["window"]
	if(!("probe_at" in s))s["probe_at"]=now+15000
	return !t["flight"] && now>=s["probe_at"]?150:0
}
function us_poll(    seq,path,i,value,rtt){
	if(!t["capacity"])return
	rtt=us_rtt()
	seq=utp_tx_poll(t,now,utp_cc_window(g,t["flight"],now,rtt));us_check(seq!=-2,"retry limit or clock")
	if(seq<0)return
	if(t["loss"])us_check(utp_cc_loss(g,t["timeout"],now),"loss feedback")
	i=0;path=dir "/payload-" seq
	if(t["len",seq]){
		while((getline value < path)>0)v[++i]=value+0
		close(path)
	}
	us_check(i==t["len",seq],"retained payload")
	us_emit(t["type",seq],seq,v,i)
	if(!t["tries",seq] && t["type",seq]!=4)s["next"]=(seq+1)%65536
	us_check(utp_cc_sent(g,i,now,rtt),"pacing feedback")
	s["active"]=now
}
function us_drain(    size,i){
	if(!r["ready"])return
	size=utp_rx_take(r,v,1000);us_check(size>0,"application read")
	for(i=1;i<=size;i++)printf "%c",v[i] > (dir "/delivery-next")
	close(dir "/delivery-next");us_emit(2,-1,v,0)
}
