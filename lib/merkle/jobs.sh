merkle_stop() {
	[ -z "$1" ] || { kill -KILL "$1" 2>/dev/null || :;wait "$1" 2>/dev/null || :; }
}
merkle_io() {
	"$@" <&6 & job=$!
	echo "$job" > job || return 1
	code=0;wait "$job" || code=$?
	: > job || return 1
	job=
	return "$code"
}
