# Ordered DATA receipt; call only after packet CRC/tag validation.
function sctp_rx_init(s,first,streams,capacity,    key) {
	if (first<0 || first>4294967295 || first!=int(first) || streams<1 || streams>65535 || streams!=int(streams) || capacity<1 || capacity>65536 || capacity!=int(capacity)) return 0
	for (key in s) delete s[key]
	s["cum"]=(first+4294967295)%4294967296; s["high"]=s["cum"]
	s["streams"]=streams; s["capacity"]=capacity; s["used"]=0
	return 1
}
# 1: stored, 2: duplicate, 0: no space/window, -1: invalid/unsupported DATA.
function sctp_rx_put(s,p,at,n,    len,t,delta,sid,seq,bits,i,old,distance,unordered,held) {
	if (s["failed"] || at<13 || at+15>n || p[at]!=0) return -1
	len=be_get(p,at+2,2)-16
	unordered=int(p[at+1]/4)%2
	if (len<1 || at+15+len>n || (unordered&&!s["unordered"])) return -1
	t=be_get(p,at+4,4); sid=be_get(p,at+8,2); seq=be_get(p,at+10,2)
	if (sid>=s["streams"]) return -1
	delta=(t-s["cum"]+4294967296)%4294967296
	if (delta==0 || delta>=2147483648 || (("seen",t) in s)) {
		if (s["dups"]<16) s["dup",++s["dups"]]=t
		return 2
	}
	if (delta>65535 || len>s["capacity"]) return 0
	held=(("defer",sid) in s)&&((t-s["defer",sid]+4294967296)%4294967296>0)&&((t-s["defer",sid]+4294967296)%4294967296<2147483648)
	if (!held&&!unordered&&(seq-s["next",sid]+65536)%65536>=32768) return -1
	bits=p[at+1]%4
	if (!held&&!unordered&&((bits>=2 && (("begin",sid,seq) in s)) || (bits%2 && (("end",sid,seq) in s)))) return -1
	distance=(s["high"]-s["cum"]+4294967296)%4294967296
	# Reclaim only unconsumed data beyond the cumulative ACK, from the high end.
	for (old=distance; len>s["capacity"]-s["used"] && old>delta; old--) {
		i=(s["cum"]+old)%4294967296
		if (("len",i) in s) sctp_rx_forget(s,i,1)
	}
	while (s["high"]!=s["cum"] && !(("seen",s["high"]) in s))
		s["high"]=(s["high"]+4294967295)%4294967296
	if (len>s["capacity"]-s["used"]) return 0
	s["len",t]=len; s["sid",t]=sid; s["ssn",t]=seq
	s["ppid",t]=be_get(p,at+12,4); s["flags",t]=bits+4*unordered
	for (i=1; i<=len; i++) s["b",t,i]=p[at+15+i]
	if(held)s["held",t]=1
	else if(unordered){if(bits>=2)sctp_rx_unordered_add(s,sid,t)}
	else{
		if (bits>=2) s["begin",sid,seq]=t
		if (bits%2) s["end",sid,seq]=t
	}
	s["used"]+=len; s["seen",t]=1
	if (delta>(s["high"]-s["cum"]+4294967296)%4294967296) s["high"]=t
	while (("seen",(s["cum"]+1)%4294967296) in s) {
		s["cum"]=(s["cum"]+1)%4294967296
		delete s["seen",s["cum"]]
	}
	return 1
}
