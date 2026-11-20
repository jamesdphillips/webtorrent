# Prune lower priorities per checklist in rounds; retain each component if the limit permits.
function ice_prepare(s,p,q,limit,    i,list,comp,total,groups,worst,progress,f,best,count,seen) {
	if(limit==0)limit=100
	if(limit<1||limit>4096||limit!=int(limit))return 0
	for(i in q)delete q[i]
	for(i=1;i<=p["n"];i++){
		p[i,"state"]="Frozen";total++
		list=p[i,"list"];comp=p[i,"component"]
		if(!count[list,comp]++)groups++
	}
	while(total>limit){
		progress=0
		for(list=1;list<=s["lists"]&&total>limit;list++){
			worst=0
			for(i=1;i<=p["n"];i++){
				comp=p[i,"component"]
				if(p[i,"list"]!=list||p[i,"state"]=="Discarded"||(count[list,comp]==1&&groups<=limit))continue
				if(!worst||ice_better(p,worst,i))worst=i
			}
			if(worst){
				p[worst,"state"]="Discarded";total--;progress++
				if(!--count[list,p[worst,"component"]])groups--
			}
		}
		if(!progress)return 0
	}
	s["pair-limit"]=limit
	s["checks"]=total
	for(i=1;i<=p["n"];i++)if(p[i,"state"]!="Discarded"){
		f=p[i,"foundation"];best=seen[f]
		if(!best || p[i,"list"]<p[best,"list"] || (p[i,"list"]==p[best,"list"] &&
			(p[i,"component"]<p[best,"component"] || (p[i,"component"]==p[best,"component"]&&ice_better(p,i,best)))))seen[f]=i
	}
	for(f in seen)p[seen[f],"state"]="Waiting"
	s["prepared"]=1
	return 1
}
