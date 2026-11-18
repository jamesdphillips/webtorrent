function assert(test,message){if(!test){print "DHT invariant: " message > "/dev/stderr";exit 1}}
function count(f,    e,n){for(e in cid)if(member[e] && fam(e)==f)n++;return n}
END {
 own="x6162636465666768696a30313233343536373839";target=own;now=1000
 for(i=1;i<=9;i++){
  e=endpoint(sprintf("x0a0000%02x%04x",i,6000+i));id=sprintf("x80%038x",i)
  candidate(e,id);promote(e,id);last=e
 }
 assert(depth[2]==1 && count(2)==8,"eight good contacts in a foreign bucket")
 assert(!member[last],"full good bucket rejects ninth contact")
 for(e in cid)if(member[e]){failed[e]=2;break}
 promote(last,cid[last]);assert(count(2)==8 && member[last],"replace failed contact")
 for(i=1;i<=9;i++){
  e=endpoint(sprintf("x0a0100%02x%04x",i,6100+i));id=substr(own,1,39) sprintf("%02x",xor32(num(substr(own,40,2)),i))
  candidate(e,id);promote(e,id)
 }
 assert(count(2)==17 && depth[2]>150,"split only the bucket containing our ID")
 for(i=1;i<=9;i++){
  e=endpoint(sprintf("x0000000000000000000000000000%04x%04x",i,6200+i));id=sprintf("x80%038x",i)
  candidate(e,id);promote(e,id)
 }
 assert(count(30)==8 && depth[30]==1,"independent IPv6 table")
 for(f=2;f<=30;f+=28)for(i=0;i<=depth[f];i++){
  id=refresh_id(f,i);p=prefix(own,id)
  assert((i==depth[f] && p>=i) || (i<depth[f] && p==i),"refresh target stays in its bucket")
 }
 # Recently verified contacts remain good through one query failure.
 assert(count(2)==17,"routing retains both near and far contacts")
 for(e in cid)if(member[e]){failed[e]=1;assert(good(e),"one failure is not bad");seen[e]=1;heard[e]=1000;now=900999;assert(good(e),"heard query extends lifetime");now=901000;assert(!good(e),"fifteen minute expiry");break}
 for(i=1;i<=1100;i++)remember(own,sprintf("x0a%06x1ae1",i))
 n=0;for(k in store)n++;assert(n==1024,"bounded peer store")
 # Questionable contacts get a second ping before removal.
 for(e in cid)if(member[e])failed[e]=0
 total=count(2)+count(30);maintain();assert(pending("")==6,"bounded stale-contact probes")
 now+=3001;expire();assert(pending("")==0 && count(2)+count(30)==total,"first ping failure retains contacts")
 maintain();assert(pending("")==6,"second stale-contact probes")
 now+=3001;expire();assert(count(2)+count(30)==total-6,"second ping failure removes bad contacts")
 for(e in cid)if(failed[e]>=2 && heard[e]>0)break
 id=cid[e];phase=4;now=heard[e]+899999;candidate(e,id)
 assert(failed[e]>=2,"bad bootstrap waits fifteen minutes")
 now++;candidate(e,id)
 assert(!failed[e] && !seen[e] && !member[e] && phase==1,"retired bootstrap retries unverified")
 print "PASS: DHT buckets, verified contacts, IPv6 isolation, refresh, stale-node pings, peer bounds"
 exit
}
