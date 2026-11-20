function clear(a,    k){for(k in a)delete a[k]}
function start(){clear(c);ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)}
function add(side,list,component,port,priority,    address){
	address=ice_endpoint(4,side=="local"?"0a000001":"c0000201",port,0)
	return ice_candidate(c,side,list,component,address,address,priority,side,"host")
}
BEGIN{
	scenario="ICE candidate cross products, priority pruning, families, scopes and admission bounds"
	start()
	for(i=1;i<=256;i++){check(add("local",1,1,10000+i,1000+i),"local admitted");check(add("remote",1,1,20000+i,2000+i),"remote admitted")}
	check(!add("local",1,1,11000,1000)&&!add("remote",1,1,21000,2000),"candidate input table bound")
	check(ice_form(s,p,q,c,100)&&p["n"]==100&&s["checks"]==100,"65536 potential pairs retain only top 100")
	for(i=1;i<=p["n"];i++){
		split(p[i,"base"],a,":");split(p[i,"remote"],b,":")
		check(a[3]==10256&&b[3]>=20157&&b[3]<=20256,"large-product exact highest-priority pairs")
	}
	start()
	for(i=1;i<=4;i++)for(j=1;j<=2;j++){add("local",i,j,10000+i*10+j,1000+i+j);add("remote",i,j,20000+i*10+j,2000+i+j)}
	check(!ice_form(s,p,q,c,7)&&!p["n"],"insufficient budget fails before publishing incomplete components")
	check(ice_form(s,p,q,c,8)&&p["n"]==8,"one pair retained for every checklist component")
	start()
	local=ice_endpoint(6,"fe800000000000000000000000000001",10001,7)
	remote=ice_endpoint(6,"fe800000000000000000000000000002",20001,0)
	check(ice_candidate(c,"local",1,1,local,local,1000,"link","host"),"scoped local")
	check(ice_candidate(c,"remote",1,1,remote,remote,2000,"link","host"),"unscoped signaled remote")
	local=ice_endpoint(6,"20010db8000000000000000000000001",10002,0)
	remote=ice_endpoint(6,"20010db8000000000000000000000002",20002,0)
	ice_candidate(c,"local",1,1,local,local,1001,"global","host")
	ice_candidate(c,"remote",1,1,remote,remote,2001,"global","host")
	add("local",1,1,10003,1002);add("remote",1,1,20003,2002)
	check(ice_form(s,p,q,c,100)&&p["n"]==3,"families and link-local/global classes never cross-pair")
	for(i=1;i<=p["n"];i++)if(index(p[i,"base"],"6:fe80")==1){split(p[i,"remote"],a,":");check(a[4]==7,"remote link-local uses local outgoing interface scope")}
	start();base=ice_endpoint(4,"0a000001",10001,0);mapped=ice_endpoint(4,"c0000202",10001,0)
	ice_candidate(c,"local",1,1,base,base,100,"host","host")
	ice_candidate(c,"local",1,1,mapped,base,150,"mapped","srflx")
	add("remote",1,1,20001,200)
	check(ice_form(s,p,q,c,100)&&p["n"]==1&&p[1,"base"]==base&&p[1,"local-priority"]==150,"reflexive base substitution prunes redundant lower-priority check")
	check(p[1,"foundation"]=="mapped:remote","winning candidate foundation survives substitution")
	start();add("local",1,1,10001,1000);add("remote",1,1,20001,2000);add("local",1,2,10002,999)
	remote=ice_endpoint(6,"20010db8000000000000000000000002",20002,0)
	ice_candidate(c,"remote",1,2,remote,remote,1999,"global","host")
	check(!ice_form(s,p,q,c,100)&&!p["n"],"unpairable required component cannot be hidden by a usable component")
	start();add("local",1,1,10001,1000);add("local",1,2,10002,999);add("remote",1,1,20001,2000)
	check(ice_form(s,p,q,c,100)&&p["n"]==1,"component count reduces to the lower advertised maximum")
	start();id=add("local",1,1,10001,1000);local=ice_endpoint(4,"0a000001",10001,0)
	split("01 01",numeric," ")
	check(ice_candidate(c,"local",numeric[1],numeric[2],local,local,1000,"local","host")==id&&c["local","n"]==1,"parsed numeric stream/component aliases do not allocate duplicate candidate identities")
	start();add("local",1,1,10001,1000);add("remote",1,1,20001,2000)
	local=ice_endpoint(4,"0a000002",10001,0);ice_local(s,local,1000,local)
	check(!ice_form(s,p,q,c,100)&&!p["n"]&&s["local-count"]==1,"forming requires reset candidate state without partial publication")
	start();add("local",1,1,10001,1000);add("remote",1,1,20001,2000)
	ice_remote(s,1,1,ice_endpoint(4,"c0000202",20001,0),2000,"r","host")
	check(!ice_form(s,p,q,c,100)&&!p["n"]&&s["remote-count"]==1,"preexisting remote state cannot cause a partially published graph")
}
