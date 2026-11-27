{for(i=1;i<=NF;i++)raw[++count]=$i}
END{
 if(count<36)exit 1
 size=raw[1]+raw[2]*256+raw[3]*65536+raw[4]*16777216
 if(size+4!=count)exit 1
 for(i=1;i<=size;i++)p[i]=raw[i+4]
 if(sctp_valid(p,size,0)!=1||p[13]!=1||be_get(p,25,2)!=65535||be_get(p,27,2)!=65535)exit 1
 end=12+be_get(p,15,2)
 for(at=33;at<=end;at+=int((length_value+3)/4)*4){
  if(at+3>end)exit 1
  type=be_get(p,at,2);length_value=be_get(p,at+2,2)
  if(length_value<4||at+length_value-1>end)exit 1
  if(type==32776){
   if(++support_parameters!=1)exit 1
   for(i=at+4;i<at+length_value;i++)if(p[i]==130)reset_chunks++
  }
 }
 if(at!=size+1)exit 1
 if(reset_chunks+0!=expected){
  print "FAIL: INIT RE-CONFIG count",reset_chunks+0,"expected",expected >"/dev/stderr"
  exit 1
 }
}
