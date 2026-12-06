# Tests

`python3 tests/lifecycle.py` (needs `pip install lupa`) runs every addon in a mock of the
WoW API, four ways:

- **fresh install**: no saved settings; loads the addon, fires its events, opens the settings
  page and presses every control, runs every slash command, then the addon's own checks.
- **update**: the previous version logs in and saves its settings; the current version loads
  on top of them and runs the full suite.
- **update, settings changed**: the previous version uses every setting and command first;
  the current version must load, open its settings and run every command without an error.
- **update from the first version**: the normal update from the oldest version in the history.

`python3 tests/lifecycle.py --all` also updates from every version in between (each after using
every setting and command), for a release that changes saved settings.

Saved settings are filled in the way the game does it: after the addon's files have run,
just before `ADDON_LOADED`. Menus are built the way the game builds them (it asks which
option is ticked straight away), which is what caught Kick Tally's load error.

The release workflow runs this first; if anything fails, nothing is released.
`python3 tests/run51.py tests/smoke.lua <AddonFolder> <AddonName>` runs one addon on its own.
