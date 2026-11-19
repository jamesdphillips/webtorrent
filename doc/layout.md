# Layout

Follow the [original layout](../.og/doc/folder-structure.md).

`bin/` holds executable commands: no extension, `#!/bin/sh`, and only a binding to `src/`. `src/` parses command arguments and presents errors and help. Reusable code lives in the subject modules under `lib/`; libraries do not call CLI files. [Modules and quotas](modules.md) · [Library entry points](library.md).

Shell files ending in `.sh` have no shebang and are not executable. Pass them to dash or source them.

`bin/` may be on PATH. Use `webtorrent` or a `webtorrent-` prefix for its commands to avoid conflicts with other tools.

Keep user help in `man/`, contributor notes in `doc/`, tests in `test/`, and saved sources in `ref/`. `AGENTS.md` files hold instructions for agents only.
