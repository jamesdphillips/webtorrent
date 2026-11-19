function contact(at,width,    i,ip,port,start) {
 port=b_bytes[at+width-2]*256+b_bytes[at+width-1]
 if(!port)return ""
 if(width==6 || (width==18 && b_hex_range(at,12)=="00000000000000000000ffff")){
  start=(width==6?at:at+12)
  if(!b_bytes[start] || b_bytes[start]>=224)return ""
  ip=b_bytes[start] "." b_bytes[start+1] "." b_bytes[start+2] "." b_bytes[start+3]
 }else{
  if(b_bytes[at]==255 || b_hex_range(at,16)=="00000000000000000000000000000000")return ""
  for(i=0;i<16;i+=2)ip=ip (i?":":"") sprintf("%x",b_bytes[at+i]*256+b_bytes[at+i+1])
 }
 return ip " " port
}
function b_hex_range(at,n,    i,s){for(i=0;i<n;i++)s=s sprintf("%02x",b_bytes[at+i]);return s}
function field(name,width,adding,    node,flags,i,e,a,k,f){
 node=b_field[root,name];if(!node){if(adding && b_field[root,name ".f"])b_fail("orphan PEX flags");return}
 fields++
 if(b_type[node]!="s" || b_length[node]%width)b_fail("invalid PEX contacts")
 flags=b_field[root,name ".f"]
 if(adding && flags && (b_type[flags]!="s" || b_length[flags]!=b_length[node]/width))b_fail("invalid PEX flags")
 for(i=0;i<b_length[node];i+=width){
  if(adding)adds++;else drops++
  e=contact(b_at[node]+i,width);if(e=="")continue
  if(duplicate[adding,e]++)b_fail("duplicate PEX contact")
  if(adding){incoming[e]=flags?b_bytes[b_at[flags]+i/width]:0}
  else removed[e]=1
 }
}
BEGIN{b_unordered=1}
END{
 if(b_bytes[1]!=20 || b_size<3)b_fail("invalid PEX frame")
 if(b_bytes[2]!=0 && b_bytes[2]!=2){print old_id+0;exit}
 if(b_bytes[2]==2 && !old_id){print 0;exit}
 b_pos=3;root=b_parse(0)
 if(b_type[root]!="d" || b_pos!=b_size+1)b_fail("invalid PEX dictionary")
 if(!b_bytes[2]){
  m=b_field[root,"m"]
  if(m && b_type[m]!="d")b_fail("invalid extension map")
  for(i=1;i<=b_count[m];i++){
   id=b_uint(b_item[m,i]);if(id>255 || (id && ids[id]++))b_fail("invalid extension ID")
  }
  node=b_field[root,"p"]
  if(node){port=b_uint(node);if(port>65535)b_fail("invalid peer listen port");if(port_file!=""){print port > port_file;close(port_file)}}
  node=b_field[m,"ut_pex"];print node?b_uint(node):old_id+0;exit
 }
 field("added",6,1);field("added6",18,1);field("dropped",6,0);field("dropped6",18,0)
 if(!fields || adds>(initial?250:50) || drops>(initial?250:50))b_fail("PEX update limit")
 for(e in incoming)if(e in removed)b_fail("PEX added/dropped overlap")
 while((getline line < state)>0){
  split(line,a," ");k=a[1] SUBSEP a[2]
  if(a[1]==source && ((a[2] " " a[3]) in removed))continue
  owners[k]=a[1];hosts[k]=a[2];ports[k]=a[3];bits[k]=a[4];count++
 }
 close(state)
 for(e in incoming){
  split(e,a," ");k=source SUBSEP a[1]
  if(!(k in hosts) && count<256){owners[k]=source;hosts[k]=a[1];ports[k]=a[2];bits[k]=incoming[e];count++}
 }
 printf "%s","" > next_state
 for(k in hosts)print owners[k],hosts[k],ports[k],bits[k] > next_state
 close(next_state);print old_id+0
}
