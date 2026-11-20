function clear(a,    k){for(k in a)delete a[k]}
BEGIN{
	scenario="ICE bounded admission matches full-list reference pruning"
	srand(37)
	for(round=1;round<=60;round++){
		clear(c);clear(lmax);clear(rmax);clear(paired);ice_reset(s,p,q,t,round%2?"controlling":"controlled","8000000000000000",0,50)
		ice_reset(rs,rp,rq,rt,s["role"],"8000000000000000",0,50)
		for(side=1;side<=2;side++)for(i=1;i<=24;i++){
			list=1+int(rand()*3);component=1+int(rand()*2);priority=1+int(rand()*2147483646)
			address=ice_endpoint(4,side==1?"0a000001":"c0000201",side*10000+i,0)
			ice_candidate(c,side==1?"local":"remote",list,component,address,address,priority,"f" i,"host")
			if(side==1&&component>lmax[list])lmax[list]=component
			if(side==2&&component>rmax[list])rmax[list]=component
		}
		for(i=1;i<=c["local","n"];i++)for(j=1;j<=c["remote","n"];j++){
			list=c["local",i,"list"];component=c["local",i,"component"]
			if(list!=c["remote",j,"list"]||component!=c["remote",j,"component"])continue
			paired[list,component]=1
			ice_pair(rs,rp,list,component,c["local",i,"base"],c["remote",j,"address"],c["local",i,"foundation"] ":" c["remote",j,"foundation"],c["local",i,"priority"],c["remote",j,"priority"])
		}
		limit=6+int(rand()*30)
		valid=1;for(list=1;list<=3;list++)for(component=1;component<=(lmax[list]<rmax[list]?lmax[list]:rmax[list]);component++)if(!paired[list,component])valid=0
		if(!valid){check(!ice_form(s,p,q,c,limit)&&!p["n"],"missing required component fails before publication");continue}
		check(ice_prepare(rs,rp,rq,limit)&&ice_form(s,p,q,c,limit),"both admission paths succeed")
		retained=0
		for(i=1;i<=rp["n"];i++)if(rp[i,"state"]!="Discarded"){
			retained++;key=rp[i,"list"] SUBSEP rp[i,"component"] SUBSEP rp[i,"base"] SUBSEP rp[i,"remote"]
			id=p["key",key]
			check(id&&p[id,"hi"]==rp[i,"hi"]&&p[id,"lo"]==rp[i,"lo"],"same retained exact-priority pair")
		}
		check(p["n"]==retained,"no extra published pair")
	}
}
