# RFC 3629 byte syntax, including shortest forms and scalar-value bounds.
function utf8_valid(b,at,n,    i,end,lead,width,j,low,high) {
    if (at<1 || n<0 || at!=int(at) || n!=int(n)) return 0
    end=at+n
    for (i=at; i<end; i++)
        if (!(i in b) || b[i]<0 || b[i]>255 || b[i]!=int(b[i])) return 0
    i=at
    while (i<end) {
        lead=b[i]; low=128; high=191
        if (lead<128) width=1
        else if (lead>=194 && lead<=223) width=2
        else if (lead>=224 && lead<=239) {
            width=3
            if (lead==224) low=160
            if (lead==237) high=159
        } else if (lead>=240 && lead<=244) {
            width=4
            if (lead==240) low=144
            if (lead==244) high=143
        } else return 0
        if (i+width>end) return 0
        for (j=1; j<width; j++)
            if (b[i+j]<(j==1 ? low : 128) || b[i+j]>(j==1 ? high : 191)) return 0
        i+=width
    }
    return 1
}
