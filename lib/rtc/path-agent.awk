$1=="path-valid"{
 connection=($5=="-"?"":ice_tcp_id($5));valid=0
 if(NF==5&&($5=="-"||connection!="")&&($5=="-"||ice_tcp_socket(k,connection,$3,$4))){
  key=$3 SUBSEP $4 SUBSEP connection
  if(key in association_paths)valid=1
  for(i=1;i<=p["valid-n"];i++){
   id=p["valid-list",i]
   if(!p[id,"invalid"]&&p[id,"base"]==$3&&p[id,"remote"]==$4&&"x"p[id,"connection"]=="x"connection)valid=1
  }
 }
 if(!valid&&audit!=""){
  print "media-rejected",$2,$3,$4,$5>>audit
  for(i=1;i<=p["n"];i++)if("x"p[i,"connection"]=="x"connection){
   print "media-pair",i,p[i,"base"],p[i,"remote"],p[i,"state"],p[i,"valid"],p[i,"remote-nominate"]+0>>audit
  }
  close(audit)
 }
 answer(valid?"VALID":"IGNORE");next
}
$1=="tcp-abort"{
 if(NF==2&&t[$2,"tcp"]!=""&&t[$2,"transaction"]==""){
  ice_tx_fail(s,p,t,$2,1);ice_tx_drop(t,$2);answer("ABORTED")
 }else answer("IGNORE")
 next
}
