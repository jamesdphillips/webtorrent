# Keep references with the project

Keep the specifications and source material the project relies on in `ref/`. Pin [upstream](glossary.md#upstream) revisions and retain licenses and original content.

Use `SOURCES` for origins and reading guidance, `UPSTREAM` for revisions and last-check dates, and `SHA256SUMS` for file hashes. For example, record which specification revision supplied a [test fixture](glossary.md#test-fixture).

Copy the attached [ref/AGENTS.md](../ref/AGENTS.md) into the project's `ref/`. Name the sources and checks for that project. Link it from the project's main `AGENTS.md` so agents read it before work based on those references.

See the [GNU SHA-2 manual](https://www.gnu.org/software/coreutils/manual/html_node/sha2-utilities.html) for hash checks. The folder and record names above are project conventions.

[Source backups and provenance](../ref/SOURCES).
