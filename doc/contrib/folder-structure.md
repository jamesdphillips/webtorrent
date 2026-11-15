# Give each folder a job

Use this project layout where it fits. Create folders as they gain useful content.

```text
bin/   commands; the thinnest possible binding
src/   source code
lib/   reusable primitives
doc/   contributor guidance
man/   user guidance
test/  validation
ref/   reference material and its upkeep rules
./env  environment setup
```

For example, keep a command's usage in `man/` and its test procedure in `doc/`. Preserve established names such as `docs/` when they serve the same purpose.

Keep reusable code in `lib/`; see [primitive](glossary.md#primitive).
