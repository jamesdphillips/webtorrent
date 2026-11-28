BEGIN{factor=1}
{
 for(i=1;i<=NF;i++){
  if(left){left--;continue}
  size+=$i*factor;factor*=256;header++
  if(header==4){
   if(size<16||size>65535){bad=1;exit 1}
   left=size;size=header=0;factor=1;frames++
  }
 }
}
END{if(bad||left||header)exit 1;print frames+0}
