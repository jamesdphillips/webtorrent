dht_token() {
	digest=$(openssl dgst -sha256 -mac HMAC -macopt "hexkey:$1" ip) || return 1
	digest=${digest##* }
	case $digest in *[!0123456789abcdef]*) return 1 ;; esac
	[ "${#digest}" -eq 64 ] || return 1
	printf 'x%.16s\n' "$digest"
}
dht_tokens() {
	if [ -z "${secret-}" ] || [ "$(($2-issued))" -ge 300000 ]; then
		previous=
		if [ -n "${secret-}" ] && [ "$(($2-issued))" -lt 600000 ]; then previous=$secret; fi
		secret=$(openssl rand -hex 32) || return 1
		issued=$2
	fi
	od -An -v -tu1 "$1" | awk '
		{for(i=1;i<=NF;i++)b[++n]=$i}
		END {
			if(n!=28 || (b[2]!=2 && b[2]!=30))exit 1
			s=b[2]==2?5:9;c=b[2]==2?4:16
			for(i=s;i<s+c;i++)printf "%c",b[i]
		}' > ip || return 1
	current_token=$(dht_token "$secret") || return 1
	previous_token=
	if [ -n "$previous" ]; then previous_token=$(dht_token "$previous") || return 1; fi
}
