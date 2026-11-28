channel_identity() {
 identity_prefix=$1
	openssl rand 8 > "$identity_prefix.seed"||return 1
	od -An -v -tu1 "$identity_prefix.seed"|awk '
	{for(i=1;i<=NF;i++)b[++n]=$i}
	END{
	    if(n!=8)exit 1
	    for(i=1;i<=4;i++){tag=tag*256+b[i];tsn=tsn*256+b[i+4]}
	    if(!tag)exit 1
	    printf "%.0f %.0f\n",tag,tsn
	}
    ' > "$identity_prefix.ids"||return 1
	(umask 077;openssl rand -hex 32 > "$identity_prefix.key") || return 1
}
