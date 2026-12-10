# Tests

`python3 tests/lifecycle.py` (needs `pip install lupa`) runs every addon in a mock of the
WoW API, these ways:

- **fresh install**: no saved settings; loads the addon, fires its events, opens the settings
  page and presses every control, runs every slash command, then the addon's own checks.
- **update**: the previous version logs in and saves its settings; the current version loads
  on top of them and runs the full suite.
- **update, settings changed**: the previous version uses every setting and command first;
  the current version must load, open its settings and run every command without an error.
- **update from the first version**: the normal update from the oldest version in the history.
- **updated mid-session**: when a version adds files, it runs with the previous version's file
  list. The game reads an addon's file list only when it starts, so someone who updates while
  playing and types `/reload` gets the new code without the new files (Buff Notice 2.5.0 stopped
  starting up that way). The addon must start, open its settings and run every command, and
  should ask for a restart. Older file lists are tried too and reported as notes.
- **shared files**: the copies of `shared/` in each addon must match (`tools/sync_shared.py`),
  and a shared file can't change without a new version of every addon that uses it. The biome
  table and biome text go out in Buff Notice and What Biome together, never in one alone.

`python3 tests/lifecycle.py --all` also updates from every version in between (each after using
every setting and command), for a release that changes saved settings.

Saved settings are filled in the way the game does it: after the addon's files have run,
just before `ADDON_LOADED`. Menus are built the way the game builds them (it asks which
option is ticked straight away), which is what caught Kick Tally's load error.

The release workflow runs this first; if anything fails, nothing is released.
`python3 tests/run51.py tests/smoke.lua <AddonFolder> <AddonName>` runs one addon on its own.
