# Repository Guide

`yodaStruct` is the Lua and Fennel binding (`dseams` on LuaRocks) for the d-SEAMS molecular trajectory analysis engine (`d-SEAMS/seams-core`).

## Layout

- `src/lua_api.cpp`, `src/luaopen.cpp`: sol2 bindings exporting `dseams_core`.
- `lua/dseams.lua`: high-level Lua API (`require("dseams")`).
- `lua/dseams.fnl`: high-level Fennel API (`(require :dseams.fnl)`), keeping full parity with `lua/dseams.lua`.
- `example_lua/*/script.lua`, `example_lua/*/script.fnl`: one script per workflow. `example_lua/library/examples.lua` runs each and checks its answers (Meson suite `examples`).
- `example_lua/library/`: runnable Lua and Fennel verification scripts exercised by Meson tests.
- `docs/orgmode/`: authoritative Org documentation sources exported to `docs/source/` via `docs/export.el`.
- `tools/seo.py`, `tools/validate_seo.py`: post-build SEO metadata, `robots.txt`, `llms.txt`, and `llms-full.txt` generator and validator.

## Build and test

```bash
meson setup bbdir --force-fallback-for=eigen3
meson compile -C bbdir
meson test -C bbdir --print-errorlogs
```

## Documentation rules

- Edit Org sources under `docs/orgmode/` and re-export with `(cd docs && emacs --batch --load export.el)`; CI checks `git diff --exit-code -- docs/source`.
- Run `python3 tools/seo.py docs/build` followed by `python3 tools/validate_seo.py docs/build` after `sphinx-build -W -b html docs/source docs/build`.
- Keep `subprojects/seams-core.wrap`, `meson.build`, `CITATION.cff`, `codemeta.json`, and `rockspec` version-aligned on release.
