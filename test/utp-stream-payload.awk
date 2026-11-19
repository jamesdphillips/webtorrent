{for(i=1;i<=NF;i++)p[++n]=$i}
END{
	if(!utp_decode(p,n,h))exit 1
	if(ack_only)print (h["ack"]==final || utp_sacked(h,p,final))?1:0
	else for(i=h["body"];i<=n;i++)printf "%c",p[i]
}
