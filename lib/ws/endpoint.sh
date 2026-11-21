wss_endpoint() {
    wss_scheme=;wss_host=;wss_port=;WSS_AUTHORITY=;WSS_TARGET=
    WSS_URL=$2;export WSS_URL
    awk -f "$WS_ROOT/request.awk" -f "$WS_ROOT/url-host.awk" -f "$WS_ROOT/url.awk" -f - >"$1/endpoint" <<'AWK'
BEGIN{
    if(!ws_url(ENVIRON["WSS_URL"],u))exit 1
    print u["scheme"];print u["host"];printf "%.0f\n",u["port"]
    print u["authority"];print u["target"]
}
AWK
    [ "$?" -eq 0 ] || return 1
    {
        read -r wss_scheme;read -r wss_host;read -r wss_port
        read -r WSS_AUTHORITY;read -r WSS_TARGET
    } <"$1/endpoint" || return 1
    export WSS_AUTHORITY WSS_TARGET
    case $wss_scheme in wss) wss_mode=tls;; ws) wss_mode=tcp;; *) return 1;;esac
}
