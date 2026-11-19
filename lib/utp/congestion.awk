function utp_cc_delta(a,b){return (a-b+6442450944)%4294967296-2147483648}
function utp_cc_init(c,packet,capacity,now,    key){
	if(!utp_uint(packet,1400) || packet<150 || !utp_uint(capacity,65536) || capacity<packet || !utp_uint(now,9007199254740991))return 0
	for(key in c)delete c[key]
	c["packet"]=packet;c["capacity"]=capacity;c["clock"]=now
	c["window"]=(2*packet<capacity?2*packet:capacity)
	return 1
}
function utp_cc_ack(c,delay,acked,limited,now,minrtt,    epoch,slot,i,base,current,d,gain,weight){
	if(!c["packet"] || !utp_uint(delay,4294967295) || !utp_uint(acked,65536) || !utp_uint(limited,1) || !utp_uint(now,9007199254740991) || now<c["clock"])return 0
	if(minrtt!="" && (minrtt<0 || minrtt>60000))return 0
	c["clock"]=now
	if(!delay && !("sample" in c))return 1
	epoch=int(now/1000);slot=epoch%120
	if(!(("epoch",slot) in c) || c["epoch",slot]!=epoch || utp_cc_delta(delay,c["base",slot])<0)c["base",slot]=delay
	c["epoch",slot]=epoch;base=delay
	for(i=0;i<120;i++)if(("epoch",i) in c && epoch-c["epoch",i]<120 && utp_cc_delta(c["base",i],base)<0)base=c["base",i]
	c["sample",c["samples"]%3]=delay;c["samples"]++;c["sample"]=delay
	current=4294967295
	for(i=0;i<3 && i<c["samples"];i++){
		d=utp_cc_delta(c["sample",i],base);if(d<0)d=0
		if(d<current)current=d
	}
	if(minrtt!="" && current>minrtt*1000)current=minrtt*1000
	c["base"]=base;c["delay"]=current
	if(!acked)return 1
	weight=(acked<c["window"]?acked/c["window"]:c["window"]/acked)
	gain=3000*(100000-current)/100000*weight
	if(gain>0 && !limited)gain=0
	c["window"]+=gain
	if(c["window"]<10)c["window"]=10
	if(c["window"]>c["capacity"])c["window"]=c["capacity"]
	return 1
}
function utp_cc_loss(c,timeout,now){
	if(!c["packet"] || !utp_uint(timeout,1) || !utp_uint(now,9007199254740991) || now<c["clock"])return 0
	c["clock"]=now
	if(timeout)c["window"]=150
	else if(!("loss_at" in c) || now-c["loss_at"]>=100){
		c["window"]*=0.5;if(c["window"]<10)c["window"]=10
	}else return 1
	c["loss_at"]=now
	return 1
}
function utp_cc_size(c,    size){
	if(!c["packet"])return -1
	size=int(c["window"])
	if(size<150)size=150
	return size<c["packet"]?size:c["packet"]
}
# Sub-packet windows allow one paced packet only when flight is empty.
function utp_cc_window(c,flight,now,rtt){
	if(!c["packet"] || !utp_uint(flight,65536) || !utp_uint(now,9007199254740991) || now<c["clock"])return -1
	if(rtt!="" && (rtt<=0 || rtt>60000))return -1
	c["clock"]=now
	if(rtt!="")c["rtt"]=rtt
	if(c["window"]>=c["packet"])return int(c["window"])
	if("sent_at" in c)c["next"]=c["sent_at"]+c["rtt"]*c["sent_size"]/c["window"]
	return !flight && now>=c["next"]?c["packet"]:0
}
function utp_cc_sent(c,size,now,rtt){
	if(!c["packet"] || !utp_uint(size,c["packet"]) || !utp_uint(now,9007199254740991) || now<c["clock"] || rtt<=0 || rtt>60000)return 0
	c["clock"]=c["sent_at"]=now;c["sent_size"]=size;c["rtt"]=rtt
	c["next"]=now+rtt*size/c["window"]
	return 1
}
