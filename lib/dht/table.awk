function load(    line,a,e){
 while((getline line < (dir "/state"))>0){
  split(line,a," ");e=a[2]
  if(a[1]=="M"){depth[2]=a[2];depth[30]=a[3];counter=a[4];phase=a[5];since=a[6];search=a[7];refresh_family=a[8];refresh_bucket=a[9]}
  if(a[1]=="C"){cid[e]=a[3];seen[e]=a[4];heard[e]=a[5];failed[e]=a[6];member[e]=a[7];asked[e]=a[8];token[e]=a[9];announced[e]=a[10]}
  if(a[1]=="P"){pe[e]=a[3];pm[e]=a[4];pt[e]=a[5];pd[e]=a[6];pi[e]=a[7]}
  if(a[1]=="V"){store[e]=a[3];expires[e]=a[4]}
  if(a[1]=="B")changed[a[2],a[3]]=a[4]
 }
 close(dir "/state")
}
function save(    e,k,a){
 printf "M %d %d %.0f %d %.0f %s %d %d\n",depth[2],depth[30],counter,phase,since,search,refresh_family,refresh_bucket > (dir "/next")
 for(e in cid)print "C",e,cid[e],seen[e]+0,heard[e]+0,failed[e]+0,member[e]+0,asked[e]+0,(token[e]==""?"-":token[e]),announced[e]+0 > (dir "/next")
 for(e in pe)print "P",e,pe[e],pm[e],pt[e],pd[e],(pi[e]==""?"-":pi[e]) > (dir "/next")
 for(e in store)print "V",e,store[e],expires[e] > (dir "/next")
 for(k in changed){split(k,a,SUBSEP);print "B",a[1],a[2],changed[k] > (dir "/next")}
 close(dir "/next")
}
function bucket(id,f,    p){p=prefix(own,id);return p<depth[f]?p:depth[f]}
function last_seen(e){return seen[e]>heard[e]?seen[e]:heard[e]}
function good(e){return seen[e]>0 && failed[e]<2 && now-last_seen(e)<900000}
function metric(id){return id=="-"?"xffffffffffffffffffffffffffffffffffffffff":distance(id,target)}
function candidate(e,id,    k,count,victim){
 if((e in cid) && failed[e]>=2 && now-heard[e]>=900000){delete cid[e];delete token[e]}
 if(!valid_endpoint(e) || (e in cid) || id==own || (id!="-" && (length(id)!=41 || id!~/^x[0-9a-f]+$/)))return
 for(k in cid){count++;if(!member[k] && !pending(k) && (failed[k]>=2 || (!seen[k] && metric(id)<metric(cid[k]))))if(victim=="" || metric(cid[k])>metric(cid[victim]))victim=k}
 if(count>=256 && victim!=""){
  delete cid[victim];delete seen[victim];delete heard[victim];delete failed[victim];delete member[victim];delete asked[victim];delete announced[victim];delete token[victim];count--
 }
 if(count<256){cid[e]=id;seen[e]=heard[e]=failed[e]=member[e]=asked[e]=announced[e]=0;if(phase==4){phase=1;search=own;since=now;reset()}}
}
function promote(e,id,    f,k,b,count,victim){
 if(id==own)return
 f=fam(e);cid[e]=id;seen[e]=now;failed[e]=0
 for(k in cid)if(k!=e && fam(k)==f && member[k] && cid[k]==id){if(good(k))return;member[k]=0}
 if(member[e]){changed[f,bucket(id,f)]=now;return}
 while(1){
  b=bucket(id,f);count=0;victim=""
  for(k in cid)if(member[k] && fam(k)==f && bucket(cid[k],f)==b){count++;if(failed[k]>=2)victim=k}
  if(victim!=""){member[victim]=0;count--}
  if(count<8){member[e]=1;changed[f,b]=now;return}
  if(b!=depth[f] || depth[f]>=159)return
  depth[f]++
 }
}
function closest(f,target,kind,    e,d,best,best_d){
 best="";best_d=""
 for(e in cid){
  if(fam(e)!=f || (kind=="" && asked[e]==2) || failed[e]>=2)continue
  if(kind=="routes" && (!member[e] || !good(e)))continue
  if(kind=="announce" && (!good(e) || token[e]=="" || token[e]=="-" || announced[e]))continue
  if(chosen[e])continue
  d=(cid[e]=="-"?"xffffffffffffffffffffffffffffffffffffffff":distance(cid[e],target))
  if(best=="" || d<best_d || (d==best_d && e<best)){best=e;best_d=d}
 }
 return best
}
function nodes(f,target,    i,e,result){
 split("",chosen);result="x"
 for(i=0;i<8;i++){e=closest(f,target,"routes");if(e=="")break;chosen[e]=1;result=result substr(cid[e],2) substr(compact(e),2)}
 return result
}
function remember(hash,p,    k,count,oldest){
 if(!valid_endpoint(endpoint(p)))return
 k=hash "|" p
 if(!(k in store)){
  for(k in store){count++;if(oldest=="" || expires[k]<expires[oldest])oldest=k}
  if(count>=1024){delete store[oldest];delete expires[oldest]}
 }
 k=hash "|" p;store[k]=p;expires[k]=now+1800000
}
