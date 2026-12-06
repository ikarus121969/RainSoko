# Agent guide

- Keep the installable skin in `RainSoko/` and tests in `tests/`. Release archives include the skin and `ThirdParty/` only.
- Preserve the byte contents and attribution of all bundled Sasquatch level files.
- Keep gameplay counters numeric in Lua. Format only on display. Preserve the solved-history reader's compatibility with legacy entries.
- Run the Lua suites in a disposable copy of the skin and record Rainmeter runtime observations separately.
- Never commit play data, imported personal collections or generated picker files. Keep third-party binaries paired with corresponding notices and source.
