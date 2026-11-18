function clear_pending(t){delete pe[t];delete pm[t];delete pt[t];delete pd[t];delete pi[t]}
function pending(e,    t,n){for(t in pe)if(e=="" || pe[t]==e)n++;return n}
function expire(    t,e,k){
 for(t in pe)if(pd[t]<=now){e=pe[t];failed[e]++;asked[e]=2;if(failed[e]>=2)member[e]=0;clear_pending(t)}
 for(k in expires)if(expires[k]<=now){delete expires[k];delete store[k]}
}
function choose_queries(f,    e,i,count,eligible){
 count=0;for(i in pe)if(fam(pe[i])==f)count++
 split("",chosen)
 for(i=0;i<8;i++){
  e=closest(f,search,"");if(e=="")break;chosen[e]=1
  if(asked[e])continue
  eligible++
  if(count>=3)continue
  query(e,phase==2?"get_peers":"find_node",search,"");asked[e]=1;count++
 }
 return eligible
}
function reset(    e){for(e in cid)asked[e]=0}
function refresh_id(f,b,    i,d,bit,text){
 text="x";for(i=0;i<160;i++){
  bit=(i<b?int(num(substr(own,2+int(i/4),1))/2^(3-i%4))%2:int(rand()*2))
  if(i==b && b<depth[f])bit=1-int(num(substr(own,2+int(i/4),1))/2^(3-i%4))%2
  d=d*2+bit;if(i%4==3){text=text sprintf("%x",d);d=0}
 }
 return text
}
function maintain(    e,k,oldest){
 while(pending("")<6){
  oldest="";for(e in cid)if(member[e] && !good(e) && !pending(e))if(oldest=="" || last_seen(e)<last_seen(oldest))oldest=e
  if(oldest=="")break
  query(oldest,"ping",own,"")
 }
 for(e in cid)if(!member[e] && good(e))promote(e,cid[e])
}
function schedule(    e,t,active,needed,i,f,b,k,a){
 expire()
 if(!phase){phase=1;search=own;since=now;reset()}
 if(phase<4){
  needed=choose_queries(2)+choose_queries(30)
  for(t in pe)if(pm[t]=="get_peers" || pm[t]=="find_node")active++
  if(!needed && !active){
   if(phase==1){phase=2;search=target;reset()}
   else if(phase==2){
    print "ready" > (dir "/ready-next")
    if(listen>0)for(f=2;f<=30;f+=28){
     split("",chosen)
     for(i=0;i<8;i++){e=closest(f,target,"announce");if(e=="")break;chosen[e]=1;query(e,"announce_peer",target,token[e]);announced[e]=1}
    }
    phase=4
   }else{changed[refresh_family,refresh_bucket]=now;phase=4}
  }
 }
 if(phase==4){
  for(f=2;f<=30;f+=28)for(b=0;b<=depth[f];b++)if(now-changed[f,b]>=900000){
   phase=3;refresh_family=f;refresh_bucket=b;search=refresh_id(f,b);changed[f,b]=now;reset();return
  }
  if(now-since>=900000){phase=2;since=now;search=target;reset();for(e in cid)announced[e]=0}
 }
 maintain()
}
function outputs(    k,p,e){
 printf "%s","" > (dir "/peers-next")
 for(k in store)if(index(k,target "|")==1 && expires[k]>now){p=endpoint(store[k]);print host(p),num(substr(p,6,4)),"-" > (dir "/peers-next")}
 close(dir "/peers-next")
 printf "%s","" > (dir "/routes-next")
 for(e in cid)if(member[e] && good(e))print cid[e],e > (dir "/routes-next")
 close(dir "/routes-next")
}
BEGIN {
 b_unordered=1;OFMT=CONVFMT="%.0f";load();srand(seed+counter+now);if(!counter)counter=seed+0
 while((getline line < (dir "/bootstrap"))>0){split(line,a," ");candidate(a[2],a[1])}
 close(dir "/bootstrap")
 printf "%s","" > (dir "/send")
 printf "%s","" > (dir "/ready-next")
}
END {if(mode=="packet")handle();schedule();outputs();save()}
