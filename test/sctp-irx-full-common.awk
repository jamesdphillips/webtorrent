# Admission receives decoded chunks: CRC/tag checks are covered by wire tests.
# Avoid repeating millions of CRC bit operations in this storage stress check.
function admit(s,t,sid,mid,fsn,flags,len,offset,    p,i,n){
	p[13]=64;p[14]=flags;be_put(p,15,20+len,2);be_put(p,17,t,4)
	be_put(p,21,sid,2);be_put(p,25,mid,4);be_put(p,29,(fsn?fsn:53),4)
	for(i=1;i<=len;i++)p[32+i]=(offset+i-1)%256
	n=12+4*int((20+len+3)/4)
	return sctp_irx_put(s,p,13,n)
}
function exact(s,sid,mid,    b,i){
	check(sctp_irx_take(s,sid,0,b)==65536&&b["mid"]==mid,"full message delivered")
	for(i=1;i<=65536;i++)check(b[i]==(i-1)%256,"every full-budget byte is exact")
}
