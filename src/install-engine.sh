set -eu
engine_dir=${XDG_CACHE_HOME:-$HOME/.cache}/webtorrent-cli/bin
mkdir -p "$engine_dir"
CGO_ENABLED=0 GOBIN="$engine_dir" "${GO:-go}" install \
    -tags=noboltdb -trimpath -ldflags='-s -w' \
    github.com/anacrolix/torrent/cmd/torrent@v1.61.0
printf 'Installed engine: %s/torrent\n' "$engine_dir"
