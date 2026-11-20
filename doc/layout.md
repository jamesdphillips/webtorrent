# Layout

Follow the [original layout](../.og/doc/folder-structure.md).

`bin/` holds the PATH-facing `webtorrent` entry point. Its object/verb form resolves an internal `{verb}-{object}` binding under `script/`, such as `info-webtorrent`. Missing bindings retain the default download form. Developer commands also stay in `script/`, outside PATH. Executable bindings have no extension, start with `#!/bin/sh`, and only bind source under `src/`.

Build helpers stay internal; do not add a public build verb or list them in user help.

`src/` parses arguments and presents errors and help. Reusable code lives in subject modules under `lib/`; libraries do not call CLI files. [Budgets](modules.md) · [Library entry points](library.md).

Files ending in `.sh` have no shebang and are not executable. Pass them to dash or source them.

Keep user help in `man/`, contributor notes in `doc/`, tests in `test/`, and saved sources in `ref/`. `AGENTS.md` files hold agent instructions only.
