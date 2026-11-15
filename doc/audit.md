# Rule audit

The rules were present but not fully followed. `doc/contrib.md` pointed at a directory through a wildcard-shaped label; it did not give a full reading path. The agent had read the rules, so discovery alone was not the cause.

Fixes:

- Replace Python tests added without the consent required by `posix-sh.md` with shell tests run through dash.
- Move app-only helpers from `lib/` to `src/`. Replace the size ratio that rewarded the wrong layout with a bound on thin wrappers.
- Link both full rule indexes from the agent's entry point. Keep shared rules in docs.
- Add glossary links, source copies, exact source records, and file hashes.
- Mark the command as a [prototype](../glossary.md#prototype) while its contract can change.

`.og/` is unchanged. [Checks](checks.md) catch mechanical gaps; the agent must still read and apply the full rules.
