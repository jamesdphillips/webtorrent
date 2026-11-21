# SHA256 precedes SHA1; only integrity and the final fingerprint survive after a MAC.
function turn_layout(b,n,a,    i,at,type,len,mac,sha1){
	for(i in a)delete a[i]
	if(n<20||n>65552||n%4)return 0
	for(i=1;i<=n;i++)if(!(i in b)||b[i]<0||b[i]>255||b[i]!=int(b[i]))return 0
	if(b[1]>=64||be_get(b,3,2)!=n-20||be_get(b,5,4)!=554869826)return 0
	for(at=21;at<=n;at+=4+int((len+3)/4)*4){
		if(at+3>n)return 0
		type=be_get(b,at,2);len=be_get(b,at+2,2)
		if(at+4+int((len+3)/4)*4>n+1)return 0
		if(type==28){
			if(mac||sha1||len<16||len>32||len%4)return 0
			mac=1;a[type]=at
		}else if(type==8){
			if(sha1||len!=20)return 0
			mac=1;sha1=1;a[type]=at
		}else if(type==32808){
			if(len!=4||at+7!=n)return 0
			a[type]=at
		}else if(!mac&&!(type in a))a[type]=at
	}
	return at==n+1
}
