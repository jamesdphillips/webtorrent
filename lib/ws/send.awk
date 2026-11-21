# Caller supplies four fresh unpredictable mask bytes for each client frame.
# Emits one complete immutable frame; no extensions or outgoing fragmentation.
function ws_send(s,opcode,p,n,mask,out,    b,i,at,key){
	if(!s["ready"]||(s["got-close"]&&opcode!=8)||!ws_uint(n,1048576))return 0
	if(s["sent-close"]&&opcode!=9&&opcode!=10)return 0
	if(opcode!=1&&opcode!=2&&opcode!=8&&opcode!=9&&opcode!=10)return 0
	if((opcode<8&&n>s["limit"])||(opcode>=8&&n>125))return 0
	for(i=1;i<=n;i++)if(!(i in p)||!ws_uint(p[i],255))return 0
	if(s["failed"]&&(opcode!=8||n<2||be_get(p,1,2)!=s["failed"]||!ws_status(s["failed"])))return 0
	if(opcode==1&&!utf8_valid(p,1,n))return 0
	if(opcode==8&&(n==1||(n&&(!ws_status(be_get(p,1,2))||!utf8_valid(p,3,n-2)))))return 0
	if(s["client"])for(i=1;i<=4;i++)if(!(i in mask)||!ws_uint(mask[i],255))return 0
	b[1]=128+opcode;b[2]=(s["client"]?128:0)+(n<126?n:(n<65536?126:127));at=3
	if(n>=126){be_put(b,3,n,(n<65536?2:8));at+=(n<65536?2:8)}
	if(s["client"]){for(i=1;i<=4;i++)b[at++]=mask[i]}
	for(i=1;i<=n;i++)b[at++]=(s["client"]?xor32(p[i],mask[(i-1)%4+1]):p[i])
	for(key in out)delete out[key]
	for(i=1;i<at;i++)out[i]=b[i]
	if(opcode==8)s["sent-close"]=1
	return at-1
}
