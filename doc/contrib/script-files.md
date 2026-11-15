# Name shell files by how they run

Under James's shell convention, executable commands have no extension and start with `#!/bin/sh`. Files ending in `.sh` are non-executable and omit the shebang; source them or pass them to a shell.

For example: run `bin/build` directly; load its helpers with `. ./src/build.sh`.

See the [dash manual](https://manpages.debian.org/bookworm/dash/dash.1.en.html#Commands) for script execution and the dot command. File extensions and permissions above are project conventions.

[Source backups and provenance](../ref/SOURCES).
