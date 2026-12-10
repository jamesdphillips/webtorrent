{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	code=ice_request_fields(b,n,a,fields,local_ufrag,remote_ufrag)
	if(!code&&"x"fields["remote-ufrag"]=="x"remote_ufrag&&fields["nominate"]&&fields["role"]=="controlling")printf "%.0f\n",fields["priority"]
}
