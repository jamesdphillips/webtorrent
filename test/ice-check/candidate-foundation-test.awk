BEGIN{
	scenario="ICE foundation identity and learned-pair scheduling"
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	for(i=1;i<=2;i++){
		local=ice_endpoint(4,"0a000001",10000+i,0);remote=ice_endpoint(4,"c0000201",20000+i,0)
		ice_candidate(c,"local",1,1,local,local,1000+i,i==1?"a/b":"a","host")
		ice_candidate(c,"remote",1,1,remote,remote,2000+i,i==1?"c":"b/c","host")
	}
	check(ice_form(s,p,q,c,100)&&p["n"]==4,"slash-bearing candidate foundations are valid")
	for(i=1;i<=p["n"];i++){foundations[p[i,"foundation"]]=1;if(p[i,"state"]=="Waiting")waiting++}
	for(key in foundations)distinct++
	check(distinct==4,"four foundation combinations cannot collapse through a legal slash")
	check(waiting==4,"distinct foundation groups each start an independent check")
	remote=ice_endpoint(4,"c0000202",22222,0)
	local=ice_endpoint(4,"0a000001",10001,0)
	id=ice_learn_check(s,p,1,1,local,remote,500)
	check(p[id,"foundation"]=="a/b:" s["remote",3,"foundation"],"learned pair retains its known local candidate foundation")
	ice_reset(s,p,q,t,"controlling","8000000000000000",0,50)
	a=ice_endpoint(4,"0a000001",10001,0);b=ice_endpoint(4,"0a000001",10002,0);d=ice_endpoint(4,"0a000002",10001,0)
	i=ice_local(s,a,1000,a,1,1);j=ice_local(s,b,999,b,1,1);k=ice_local(s,d,998,d,1,1)
	check(s["local",i,"foundation"]==s["local",j,"foundation"],"same base IP and type across ports shares fallback foundation")
	check(s["local",i,"foundation"]!=s["local",k,"foundation"],"different base IP gets a separate fallback foundation")
	mapped=ice_endpoint(4,"c0000203",10001,0);k=ice_local(s,mapped,500,a,1,1,"","prflx")
	check(s["local",i,"foundation"]!=s["local",k,"foundation"],"peer-reflexive and host types have different foundations")
	a=ice_endpoint(6,"fe800000000000000000000000000001",10001,7);b=ice_endpoint(6,"fe800000000000000000000000000001",10001,8)
	i=ice_local(s,a,1000,a,1,1);j=ice_local(s,b,999,b,1,1)
	check(s["local",i,"foundation"]!=s["local",j,"foundation"],"different link-local scopes keep separate foundation identities")
	a=ice_endpoint(4,"0a000003",10001,0);b=ice_endpoint(4,"0a000003",10002,0)
	i=ice_local(s,a,1000,a,1,1,"chosen");j=ice_local(s,b,999,b,1,1)
	check(s["local",i,"foundation"]==s["local",j,"foundation"],"fallback reuses an existing supplied foundation for the same base IP/type")
	count=s["local-count"];check(!ice_local(s,"invalid",100,"invalid",1,1,"bad:foundation")&&s["local-count"]==count,"invalid supplied foundation cannot allocate a candidate")
}
