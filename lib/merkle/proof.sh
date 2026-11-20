v2_proof() (
	[ "$#" -eq 6 ] || exit 1
	merkle_launch "$1" "$5" proof "$2" "$3" "$4" "$6"
)
merkle_proof_prepare() {
	proof_index=$4;proof_count=$5;proof_layers=$6;expected=$7
	case $4:$5:$6 in *[!0-9:]*) return 1 ;; esac
	[ "$proof_index" -le 4294967295 ] && [ "$proof_layers" -le 52 ] || return 1
	[ "$proof_count" -ge 2 ] && [ "$proof_count" -le 512 ] && [ "$((proof_index%proof_count))" -eq 0 ] || return 1
	count=$proof_count;proof_log=0
	while [ "$count" -gt 1 ] && [ "$((count%2))" -eq 0 ];do count=$((count/2));proof_log=$((proof_log+1));done
	[ "$count" -eq 1 ] && [ "$2" -ge "$(($1+proof_log))" ] && [ "$proof_layers" -lt "$(($2-$1))" ] || return 1
	span=1;level=$1
	while [ "$level" -lt "$2" ];do span=$((span*2));level=$((level+1));done
	[ "$((proof_index+proof_count))" -le "$span" ] || return 1
	proof_extra=$((proof_layers-proof_log+1));[ "$proof_extra" -ge 0 ] || proof_extra=0
	[ "$(($1+proof_log+proof_extra))" -eq "$2" ] || return 1
	bytes=$(((proof_count+proof_extra)*32))
	merkle_io dd bs=1 count="$((bytes+1))" > input 2>/dev/null || return 1
	[ "$(wc -c < input)" -eq "$bytes" ] || return 1
	merkle_io dd if=input of=current bs=32 count="$proof_count" 2>/dev/null
}
merkle_proof_finish() {
	at=$proof_count;index=$((proof_index/proof_count))
	while [ "$proof_extra" -gt 0 ];do
		merkle_io dd if=input of=uncle bs=32 skip="$at" count=1 2>/dev/null || return 1
		if [ "$((index%2))" -eq 0 ];then merkle_io cat current uncle > pair
		else merkle_io cat uncle current > pair;fi || return 1
		merkle_io openssl dgst -sha256 -binary pair > next && merkle_io mv next current || return 1
		index=$((index/2));at=$((at+1));proof_extra=$((proof_extra-1))
	done
	[ "$(od -An -v -tx1 current | tr -d ' \n')" = "$expected" ]
}
