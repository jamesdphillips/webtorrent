# Offline content manifests. Neither verification nor preparation starts helpers.
pin_hashes() (
 cd "$1"||exit 1
 if [ ! -s "$2" ];then : >"$3";exit;fi
 xargs -0 sh -c '
lf="
"
cr=$(printf "\r")
for name do
 case $name in *"$lf"*|*"$cr"*|*\\*) exit 1;;esac
done' sh <"$2"||exit 1
 sums=$(mktemp /private/tmp/webtorrent-pin-sums.XXXXXXXX)||exit 1
 trap 'rm -f "$sums"' 0
 xargs -0 shasum -a 256 <"$2" >"$sums"||exit 1
 LC_ALL=C sort "$sums" >"$3"
)
implementation_roots() (
 cd "$1"||exit 1
 for name in lib src bin script;do [ -d "$name" ]||exit 1;printf '%s\n' "$name";done
 if [ -e data ]||[ -L data ];then [ -d data ]||exit 1;printf 'data\n';fi
)
implementation() (
 base=$1;output=$2
 tmp=$(mktemp -d /private/tmp/webtorrent-source-pin.XXXXXXXX)||exit 1
 trap 'rm -rf "$tmp"' 0
 cd "$base"||exit 1
 roots=$(implementation_roots "$PWD")||exit 1
 set -- $roots
 find -L "$@" ! -type f ! -type d -print >"$tmp/types"||exit 1
 [ ! -s "$tmp/types" ]||exit 1
 find -L "$@" -type f ! -name .DS_Store -print0 >"$tmp/files"||exit 1
 pin_hashes "$PWD" "$tmp/files" "$output"
)
fixture_manifest() (
 base=$1;output=$2
 tmp=$(mktemp -d /private/tmp/webtorrent-fixture-pin.XXXXXXXX)||exit 1
 trap 'rm -rf "$tmp"' 0
 cd "$base"||exit 1
 # Runtime results belong in case trees or results/; inputs at the root freeze.
 find . ! -name . -prune -type f ! -name fixture.sha256 \
  ! -name LOCAL-RTC-APPROVED ! -name results ! -name 'results.*' \
  -print0 >"$tmp/files"||exit 1
 for name in v4-dash v6-system;do
  [ -d "$name" ]&&[ ! -L "$name" ]||exit 1
  for file in "$name/"*.bin "$name/"*.hex;do
   [ -e "$file" ]||continue
   [ -f "$file" ]&&[ ! -L "$file" ]||exit 1
   printf './%s\000' "$file" >>"$tmp/files"||exit 1
  done
 done
 pin_hashes "$PWD" "$tmp/files" "$output"
)
snapshot_check() (
 base=$(CDPATH= cd -P -- "$1"&&pwd)||exit 1
 [ -f "$base/prepared-ready" ]&&[ -f "$base/implementation.sha256" ]||exit 1
 [ -d "$base/project" ]&&[ ! -L "$base/project" ]||exit 1
 tmp=$(mktemp -d /private/tmp/webtorrent-source-check.XXXXXXXX)||exit 1
 trap 'rm -rf "$tmp"' 0
 fixture_manifest "$base" "$tmp/fixture"||exit 1
 cmp -s "$base/fixture.sha256" "$tmp/fixture"||exit 1
 IFS= read -r source <"$base/source-path"||exit 1
 implementation_roots "$source" >"$tmp/source-dirs"||exit 1
 implementation_roots "$base/project" >"$tmp/snapshot-dirs"||exit 1
 cmp -s "$base/implementation.dirs" "$tmp/source-dirs"&&
  cmp -s "$base/implementation.dirs" "$tmp/snapshot-dirs"||exit 1
 implementation "$source" "$tmp/source"||exit 1
 implementation "$base/project" "$tmp/snapshot"||exit 1
 cmp -s "$base/implementation.sha256" "$tmp/source"&&
  cmp -s "$base/implementation.sha256" "$tmp/snapshot"||exit 1
 printf 'PASS: original source, snapshot, browser fixture and payload hashes\n'
)
