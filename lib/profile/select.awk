NR==FNR{if($1 in dep)exit 1;dep[$1]=$0;next}
NF{if(NF!=1||$1!~/^[a-z][a-z0-9-]*$/||!($1 in dep)||($1 in chosen))exit 1;chosen[$1]=1;order[++count]=$1}
END{
 if(!("required" in dep))exit 1
 for(m in dep)if(m=="required"||m in chosen){
  n=split(dep[m],a," ");for(i=2;i<=n;i++)if(!(a[i] in chosen))bad=1
 }
 if(bad)exit 1
 for(i=1;i<=count;i++)print order[i]
}
