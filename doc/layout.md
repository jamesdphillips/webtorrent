# Layout

Follow the [original layout](../.og/doc/folder-structure.md).

`bin/` holds executable commands: no extension, `#!/bin/sh`, and only a binding to `src/`. Put app code in `src/` and shared helpers in `lib/`.

Shell files ending in `.sh` have no shebang and are not executable. Pass them to dash or source them.

Keep user help in `man/`, contributor notes in `doc/`, tests in `test/`, and saved sources in `ref/`. `AGENTS.md` files hold instructions for agents only.
