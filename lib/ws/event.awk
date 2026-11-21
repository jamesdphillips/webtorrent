function ws_finish(s,m,out,    i,key,n,code,b,event){
	s["phase"]="first"
	if(s["opcode"]>=8){
		n=s["length"]
		for(i=1;i<=n;i++)b[i]=s["control",i]
		if(s["opcode"]==8){
			if(n==1)return ws_bad(s,m,1002)
			code=(n?be_get(b,1,2):1005)
			if(n&&!ws_status(code))return ws_bad(s,m,1002)
			if(n&&!utf8_valid(b,3,n-2))return ws_bad(s,m,1007)
		}
		for(key in out)delete out[key]
		out["opcode"]=s["opcode"];out["size"]=n
		for(i=1;i<=n;i++){out[i]=b[i];delete s["control",i]}
		if(s["opcode"]==8){
			out["code"]=code;s["got-close"]=1
			for(key in m)delete m[key]
			s["message-size"]=s["message-op"]=0;return 4
		}
		return s["opcode"]==9?2:3
	}
	if(!s["fin"])return 0
	n=s["message-size"]
	if(s["message-op"]==1&&!utf8_valid(m,1,n))return ws_bad(s,m,1007)
	for(key in out)delete out[key]
	out["opcode"]=s["message-op"];out["size"]=n
	for(i=1;i<=n;i++){out[i]=m[i];delete m[i]}
	s["message-size"]=s["message-op"]=0;return 1
}
