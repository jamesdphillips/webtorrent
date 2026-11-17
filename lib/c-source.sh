# Expand one level of local headers; shcc has no local include lookup yet.
c_source() {
    awk -v directory="$(dirname "$1")" '
        /^#include "[^"]+"$/ {
            path = substr($0, 11, length($0) - 11)
            path = directory "/" path
            while ((result = (getline line < path)) > 0) print line
            close(path)
            if (result < 0) exit 1
            next
        }
        { print }
    ' "$1"
}
