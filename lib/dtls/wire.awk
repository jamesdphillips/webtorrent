# Count local DTLS application records only while message mapping is unambiguous.
function dtls_wire_lost(s){s["failed"]=1;return -1}
function dtls_wire_track(s,b,n,    i,at,len,kind,v,e,q,epoch,seq,count,records,app){
	if(s["failed"])return -1
	if(!uint(n,65535)||n<13)return dtls_wire_lost(s)
	for(i=1;i<=n;i++)if(!(i in b)||!uint(b[i],255))return dtls_wire_lost(s)
	epoch=s["epoch"]+0;seq=s["seq"]+0;count=s["count"]+0
	for(at=1;at<=n;at+=13+len){
		if(at+12>n)return dtls_wire_lost(s)
		kind=b[at];v=be_get(b,at+1,2);e=be_get(b,at+3,2);q=be_get(b,at+5,6);len=be_get(b,at+11,2)
		if(kind<20||kind>24||(v!=65277&&v!=65279)||len>18432||at+12+len>n)return dtls_wire_lost(s)
		records++
		if(!e){if(kind==23)return dtls_wire_lost(s)}
		else if(e<epoch){if(kind==23)return dtls_wire_lost(s)}
		else{
			if(e>epoch+1||(e==epoch?q!=seq+1:q!=0))return dtls_wire_lost(s)
			epoch=e;seq=q
		}
		if(kind==23)app++
	}
	if(app&&(records!=1||count>=9007199254740991))return dtls_wire_lost(s)
	s["epoch"]=epoch;s["seq"]=seq;s["count"]=count+app
	return app?s["count"]:0
}
