set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)||exit 1
. "$here/pins.sh"
snapshot_check "$here"
