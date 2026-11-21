{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	code=ice_request_fields(b,n,a,fields,local_ufrag,remote_ufrag)
	if(!code&&fields["nominate"]&&fields["role"]=="controlling")printf "%.0f\n",fields["priority"]
}
