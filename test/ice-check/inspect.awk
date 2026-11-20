{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(kind=="request"){
		code=ice_request_fields(b,n,a,result,local_ufrag,remote_ufrag)
		if(code){print "request error " code > "/dev/stderr";exit 1}
		print result["role"],result["tie"],result["priority"],result["nominate"],result["transaction"],result["remote-ufrag"]
	}else{
		if(!ice_response_fields(b,n,a,result,transaction))exit 1
		print result["code"],result["family"],result["address"],result["port"]
	}
}
