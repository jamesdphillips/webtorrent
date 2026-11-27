# Match one locally produced datagram against the bounded plaintext queue.
BEGIN{
 path=directory "/state";found=(getline line <path);close(path)
 if(found>=0){
  if(split(line,f," ")!=4||!uint(f[1],65535)||!uint(f[2],281474976710655)||!uint(f[3],9007199254740991)||!uint(f[4],65535))exit 1
  s["epoch"]=f[1];s["seq"]=f[2];s["count"]=f[3];s["suite"]=f[4]
 }
}
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
 if(found>=0&&length(s["epoch"])==0)exit 1
 id=dtls_wire_track(s,b,n)
 if(id<0||s["epoch"]>1)exit 1
 if(id){
  if(split(cipher,f," ")!=4)exit 1
  for(i=1;i<=4;i++)if(!uint(f[i],255))exit 1
  suite=f[1]+256*f[2];version=f[3]+256*f[4]
  if(version!=65277||(suite!=49195&&suite!=49196)||(s["suite"]&&suite!=s["suite"])||be_get(b,2,2)!=version)exit 1
  slot=directory "/" (id%64);found=(getline line <slot);close(slot)
  if(found!=1||split(line,f," ")!=2||f[1]!=id||!uint(f[2],4096)||!f[2]||n!=f[2]+37)exit 1
  s["suite"]=suite
 }
 printf "%.0f %.0f %.0f %.0f\n",s["epoch"],s["seq"],s["count"],s["suite"] >path;close(path)
 printf "%.0f %d\n",id,n
}
