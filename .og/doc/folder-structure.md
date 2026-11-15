```text
bin/   commands; the thinnest possible binding
src/   source code
lib/   reusable primitives & compounds
doc/   audience: contributors, stakeholders, & explorers
man/   audience: end users; primarily usage instruction
ref/   reference material and its upkeep rules
demo/  exhaustive demonstration of the work
test/  test/ if demo/ work to spec/
spec/  codified spec/ of demo/
./env  environment setup
```

For example, keep a command's usage in `man/` and its test procedure in `doc/`. Preserve established names such as `doc/` when they serve the same purpose.

Keep reusable code in `lib/`; see [primitive](glossary.md#primitive).
