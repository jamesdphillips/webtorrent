# POSIX shell scripts

Unless you absolutely cannot and have express consent write using [POSIX](glossary.md#posix) shell-compliant script. Use `dash` to validate.

Use the [POSIX shell language](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html) as the specification and the [dash manual](https://manpages.debian.org/bookworm/dash/dash.1.en.html) for test options. Passing dash tests alone does not prove POSIX conformance.

[Source backups and provenance](../ref/SOURCES).

Test extensions with `dash test/extensions.sh` and `dash test/web-extension.sh`. Cover lookup order, built-in precedence, argument boundaries, streams, and failure statuses. Test adapters and standalone tools separately; local media tests need no YouTube request.
