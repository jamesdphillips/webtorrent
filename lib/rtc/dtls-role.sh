dtls_role_choose() {
    DTLS_SETUP=;CHANNEL_DTLS_CLIENT=
    dtls_preference=${BROWSER_DTLS_ROLE-auto};dtls_context=${2-offer}
    case $dtls_preference in auto|client|server) ;;*) return 1;;esac
    case $dtls_context in offer|answer) ;;*) return 1;;esac
    dtls_remote_setup=$(awk '
        {sub(/\r$/,"")}
        /^m=/{if($1!="m=application"||++media>1)bad=1}
        /^a=setup:/{if(seen[media]++)bad=1;setup[media]=substr($0,9)}
        END{if(bad||media!=1)exit 1;print (1 in setup?setup[1]:setup[0])}
    ' "$1") || return 1
    case $dtls_context:$dtls_remote_setup in answer:actpass) return 1;;esac
    case $dtls_remote_setup in
        actpass) dtls_selected=client;[ "$dtls_preference" != server ] || dtls_selected=server ;;
        active) [ "$dtls_preference" != client ] || return 1;dtls_selected=server ;;
        passive) [ "$dtls_preference" != server ] || return 1;dtls_selected=client ;;
        *) return 1 ;;
    esac
    if [ "$dtls_selected" = client ];then DTLS_SETUP=active;CHANNEL_DTLS_CLIENT=yes
    else DTLS_SETUP=passive;CHANNEL_DTLS_CLIENT=no;fi
    export CHANNEL_DTLS_CLIENT
}
