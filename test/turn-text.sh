set -eu
[ "$#" -le 1 ]||exit 2
project=${1-$(CDPATH= cd "$(dirname "$0")/.."&&pwd)}
helpers=$(CDPATH= cd "$(dirname "$0")/turn-text"&&pwd)
for runner in dash /bin/sh;do
 "$runner" "$helpers/model.sh" "$project" "$helpers"
done
