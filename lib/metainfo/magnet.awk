function fail(message) { print "webtorrent: invalid magnet: " message > "/dev/stderr"; exit 1 }
function hex(text,    i,n,c) {
	text=tolower(text); n=0
	for(i=1;i<=length(text);i++) {
		c=index("0123456789abcdef",substr(text,i,1))-1
		if(c<0) fail("bad percent escape")
		n=n*16+c
	}
	return n
}
function decode(text,    i,c,n,out) {
	for(i=1;i<=length(text);i++) {
		c=substr(text,i,1)
		if(c=="%") {
			if(i+2>length(text)) fail("truncated percent escape")
			n=hex(substr(text,i+1,2)); if(!n) fail("zero byte in parameter")
			c=sprintf("%c",n); i+=2
		}
		out=out c
	}
	if(out~/[[:cntrl:]]/) fail("control character in parameter")
	return out
}
function topic(text,    i,c,n,bits,out,byte) {
	text=toupper(text)
	if(length(text)==40 && text~/^[0-9A-F]+$/) return tolower(text)
	if(length(text)!=32) fail("expected hex or base32 info hash")
	for(i=1;i<=32;i++) {
		c=index("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567",substr(text,i,1))-1
		if(c<0) fail("bad base32 hash")
		n=n*32+c; bits+=5
		if(bits>=8) {
			bits-=8; byte=int(n/(2^bits)); n%=2^bits
			out=out sprintf("%02x",byte)
		}
	}
	return out
}
function peer(value,    host,port,at) {
	if(substr(value,1,1)=="[") {
		at=index(value,"]:"); if(!at) fail("invalid peer address")
		host=substr(value,2,at-2); port=substr(value,at+2)
	} else {
		host=value; sub(/:[^:]*$/,"",host)
		port=substr(value,length(host)+2)
		if(host==value || host~/:/) fail("invalid peer address")
	}
	if(host!~/^[A-Za-z0-9:][A-Za-z0-9.:-]*$/ || length(host)>255 || port!~/^[0-9]+$/ || port+0<1 || port+0>65535)
		fail("invalid peer address")
	printf "%s %.0f -\n",host,port > (directory "/magnet-peers")
}
{ if(NR!=1) fail("unexpected newline"); uri=$0 }
END {
	if(tolower(substr(uri,1,8))!="magnet:?") fail("expected magnet URI")
	query=substr(uri,9); sub(/#.*/,"",query)
	printf "%s","" > (directory "/magnet-peers")
	printf "%s","" > (directory "/trackers")
	n=split(query,parameters,"&")
	for(i=1;i<=n;i++) {
		at=index(parameters[i],"="); if(!at) continue
		key=decode(substr(parameters[i],1,at-1)); value=decode(substr(parameters[i],at+1))
		if(key=="tr") { at=index(value,":"); value=tolower(substr(value,1,at)) substr(value,at+1) }
		if(key=="xt" && tolower(substr(value,1,9))=="urn:btih:") {
			hash=topic(substr(value,10))
			if(found!="" && hash!=found) fail("conflicting info hashes")
			found=hash
		} else if(key=="xt" && tolower(substr(value,1,9))=="urn:btmh:") {
			hash=tolower(substr(value,10))
			if(length(hash)!=68 || substr(hash,1,4)!="1220" || hash!~/^[0-9a-f]+$/)fail("expected SHA-256 multihash")
			hash=substr(hash,5)
			if(v2_found!="" && hash!=v2_found)fail("conflicting v2 info hashes")
			v2_found=hash
		} else if(key=="tr" && value~/^(https?|udp|wss?):\/\// && value!~/[[:space:]]/) {
			if(!seen[value]++) { trackers[++count]=value; print value > (directory "/trackers") }
		} else if(key=="x.pe") peer(value)
	}
	if(found=="" && v2_found=="") fail("missing info hash")
	if(v2_found!="")for(i=1;i<=64;i+=2)printf "%c",hex(substr(v2_found,i,2)) > (directory "/info-full")
	if(found==""){found=v2_found;print "yes" > (directory "/magnet-v2")}
	for(i=1;i<=40;i+=2) printf "%c",hex(substr(found,i,2)) > (directory "/info-sha")
	printf "d" > (directory "/magnet-prefix")
	if(count) {
		printf "8:announce%d:%s13:announce-listl",length(trackers[1]),trackers[1] > (directory "/magnet-prefix")
		for(i=1;i<=count;i++) printf "l%d:%se",length(trackers[i]),trackers[i] > (directory "/magnet-prefix")
		printf "e" > (directory "/magnet-prefix")
	}
	printf "4:info" > (directory "/magnet-prefix")
	print 1 > (directory "/total")
}
