# HTTP resume

Saved [BEP 19](../ref/SOURCES) defines HTTP seed layout and byte-range resume. `lib/resume/http.sh` keys provisional files by metadata and seed URL. Each request copies saved bytes to a private incoming file. Curl continues from its current length. Range errors 33/36 retry from zero; final length and every torrent piece hash must match before output appears. A failed hash discards that seed's provisional files; a reused bad prefix gets one fresh attempt.

Shutdown stops and waits for curl before renaming its flushed bytes into the cache. HTTP bytes remain unverified until the complete payload passes piece checks. No cached header or timestamp substitutes for those hashes.

Run `dash test/resume-http.sh` for dropped transfers, ranges, ignored ranges, changed bytes, corrupt full caches, TERM during a stalled response, multi-file pieces, and offline cache reads. Set `RESUME_HTTP_SHELL=/bin/sh` to check the OS shell. [User guide](../man/resume.md).
