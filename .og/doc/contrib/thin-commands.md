Keep [command entry points](glossary.md#command-entry-point) small. Put the work in source modules; extract reusable parts when they have a clear purpose.

For example, `bin/build` can load build steps from `src/cli.sh` and shared helpers from `lib/`. These folder names are one useful layout.

Thinnest possible binding nothing more.
