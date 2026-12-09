set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
project=${1-$here/..}
case $# in 0|1) exec dash "$here/safari-torrent/prepare.sh" "$project";;
 2) exec dash "$here/safari-torrent/prepare.sh" "$project" "$2";;*) exit 2;;esac
