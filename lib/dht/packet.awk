function valid_contacts(node,stride){return !node || (b_type[node]=="s" && b_length[node]%stride==0)}
function learn(node,stride,    at,id,ep){
 for(at=b_at[node];node && at<b_at[node]+b_length[node];at+=stride){
  id=raw(at,20);ep=endpoint(raw(at+20,stride-20));candidate(ep,id)
 }
}
function handle(    root,ep,y,t,a,r,id,q,method,hash,node,i,f,w,want4,want6,result,values,p,k,port,tok){
 if(b_size<29)return
 ep=raw(1,28);f=fam(ep);if(f!=2 && f!=30)return
 b_pos=29;root=b_parse(0)
 if(b_type[root]!="d" || b_pos!=b_size+1)return
 t=blob(b_field[root,"t"]);if(t=="" || length(t)>129)return
 y=blob(b_field[root,"y"])
 if(y!="x71"){
  if(!(t in pe) || pe[t]!=ep)return
  if(y=="x65"){fail_node(ep);clear_pending(t);return}
  if(y!="x72")return
  r=b_field[root,"r"];id=blob(b_field[r,"id"])
  if(length(id)!=41 || id==own || (seen[ep] && pi[t]!="-" && pi[t]!=id))return
  if(!valid_contacts(b_field[r,"nodes"],26) || !valid_contacts(b_field[r,"nodes6"],38))return
  node=b_field[r,"values"]
  if(node){if(b_type[node]!="l")return;for(i=1;i<=b_count[node];i++)if(b_type[b_item[node,i]]!="s" || (b_length[b_item[node,i]]!=6 && b_length[b_item[node,i]]!=18))return}
  if(pm[t]=="get_peers"){
   tok=blob(b_field[r,"token"]);if(length(tok)<3 || length(tok)>1025)return
   token[ep]=tok
   for(i=1;i<=b_count[node];i++)remember(pt[t],blob(b_item[node,i]))
  }
  promote(ep,id);learn(b_field[r,"nodes"],26);learn(b_field[r,"nodes6"],38)
  clear_pending(t);return
 }
 a=b_field[root,"a"];id=blob(b_field[a,"id"])
 if(b_type[a]!="d" || length(id)!=41){error(ep,t,203);return}
 if((ep in cid) && cid[ep]==id && seen[ep]){heard[ep]=now;failed[ep]=0}
 q=blob(b_field[root,"q"]);method=methods[q]
 if(method=="ping"){response(ep,t,"64323a6964" hs(own));return}
 if(method==""){error(ep,t,204);return}
 hash=blob(b_field[a,method=="find_node"?"target":"info_hash"])
 if(length(hash)!=41){error(ep,t,203);return}
 if(method=="announce_peer"){
  tok=blob(b_field[a,"token"])
  if(tok=="" || (tok!=current_token && (previous_token=="" || tok!=previous_token))){error(ep,t,203);return}
  node=b_field[a,"implied_port"]
  if(node && b_type[node]!="i"){error(ep,t,203);return}
  if(node && b_value[node]+0)port=num(substr(ep,6,4))
  else {node=b_field[a,"port"];if(b_type[node]!="i"){error(ep,t,203);return};port=b_value[node]+0}
  if(port<1 || port>65535 || port!=int(port)){error(ep,t,203);return}
  p=compact(ep);p=substr(p,1,length(p)-4) sprintf("%04x",port)
  remember(hash,p)
  response(ep,t,"64323a6964" hs(own));return
 }
 want4=(f==2);want6=(f==30);node=b_field[a,"want"]
 if(node){want4=want6=0;if(b_type[node]!="l"){error(ep,t,203);return};for(i=1;i<=b_count[node];i++){w=blob(b_item[node,i]);if(w=="x6e34")want4=1;if(w=="x6e36")want6=1}}
 result="64323a6964" hs(own)
 if(want4)result=result "353a6e6f646573" hs(nodes(2,hash))
 if(want6)result=result "363a6e6f64657336" hs(nodes(30,hash))
 if(method=="get_peers"){
  if(current_token==""){error(ep,t,202);return}
  result=result "353a746f6b656e" hs(current_token);values="";i=0
  for(k in store)if(index(k,hash "|")==1 && expires[k]>now && length(store[k])==(f==2?13:37) && i++<8)values=values hs(store[k])
  if(values!="")result=result "363a76616c7565736c" values "65"
 }
 response(ep,t,result)
}
BEGIN {methods["x70696e67"]="ping";methods["x66696e645f6e6f6465"]="find_node";methods["x6765745f7065657273"]="get_peers";methods["x616e6e6f756e63655f70656572"]="announce_peer"}
