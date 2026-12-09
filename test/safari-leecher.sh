set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
exec dash "$here/safari-leecher/prepare.sh" "$@"
