# Call in a private fixture directory. No production parser or encoder is used.
early_sign() {
	request_file=$1;password=$2;output_file=$3
	openssl dgst -sha1 -hmac "$password" -binary "$request_file" >"$work/early.mac"||return 1
	[ "$(wc -c <"$work/early.mac")" -eq 20 ]||return 1
	{
		cat "$request_file"
		printf '\000\010\000\024'
		cat "$work/early.mac"
	} >"$work/early.integrity"||return 1
	od -An -v -tu1 "$work/early.integrity"|awk -f "${STUN_WIRE_ROOT-$EARLY_ROOT}/fingerprint.awk" >"$output_file"
}
early_check_response() {
	response_file=$1;password=$2;transaction=$3
	od -An -v -tu1 "$response_file" >"$work/early.response.bytes"||return 1
	awk -v transaction="$transaction" -v mode=integrity -v expected="$work/early.expected" \
		-f "${STUN_WIRE_ROOT-$EARLY_ROOT}/inspect.awk" "$work/early.response.bytes" >"$work/early.input"||return 1
	openssl dgst -sha1 -hmac "$password" -binary "$work/early.input" >"$work/early.actual"||return 1
	cmp "$work/early.expected" "$work/early.actual"||return 1
	awk -v transaction="$transaction" -v mode=fields -f "${STUN_WIRE_ROOT-$EARLY_ROOT}/inspect.awk" "$work/early.response.bytes"
}
