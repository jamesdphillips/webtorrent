BEGIN{
 for(i=1;i<=13+size;i++)b[i]=0
 b[1]=kind;be_put(b,2,(version?version:65277),2);be_put(b,4,epoch,2);be_put(b,6,seq,6);be_put(b,12,size,2)
 for(i=1;i<=13+size;i++)printf "%c",b[i]
}
