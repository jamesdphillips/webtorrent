set -eu
root=$1;owner=$2
trap 'printf "forced\n" >"$root/actor-result";exit 143' HUP INT TERM
printf '%s\n' "$$" >"$root/owner"
: >"$root/actor-ready"
while [ ! -f "$root/release" ];do kill -0 "$owner";sleep .02;done
printf 'released\n' >"$root/actor-result"
printf '0\n' >"$root/owner.status"
