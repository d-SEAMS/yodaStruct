# Changelog

All notable changes to this project are documented in this file.

The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Unreleased notes live in [`changelog.d/`](changelog.d/) and are assembled
by [towncrier](https://towncrier.readthedocs.io/).

<!-- towncrier release notes start -->

## [2.20.1] - 2026-12-23

### Changed

- Meson and Nix use seams-core 2.20.1, which takes linkcell 0.8.8. No result
  changes. The
  [engine changelog](https://github.com/d-SEAMS/seams-core/blob/v2.20.1/CHANGELOG.md)
  lists what is new.

### Fixed

- `codemeta.json` names the day of the release.


## [2.20.0] - 2026-12-22

### Added

- The usertypes `PointCloud`, `RingUpdater` and `AffiliationUpdater` are on
  `dseams.core`: a script makes an empty cloud with
  `dseams.core.PointCloud.new()`.

### Changed

- Every function on `dseams.core` takes a neighbour list, ring list or value list
  as a Lua table or as container userdata, and `calcRDF` and `clusterAnalysis`
  fill either one in place. `chillPlus_cij`, `chillPlus_iceType`, `chill_cij`,
  `chill_iceType`, `averageQ6`, `modifyChill`, `clusterAnalysis`,
  `recenterCluster`, `calcRDF`, `writeHistogram`,
  `bulkTopologicalNetworkCriterion` and the two slice selections raised an error
  for a table.
- Meson and Nix use seams-core 2.20.0. Two atoms are neighbours when their
  nearest images are strictly closer than the cutoff, and a pair within
  rounding of the cutoff is settled exactly from the stored coordinates. The
  list no longer depends on the box origin, the atom order or the number of
  threads. The
  [engine changelog](https://github.com/d-SEAMS/seams-core/blob/v2.20.0/CHANGELOG.md)
  lists the corrections to RDF bins, Steinhardt orders, SOAP and ion shells.

### Deprecated

- The Meson option `with_rgsafemath` is deprecated. Every engine has
  rgsafemath, so `enabled` changes nothing and `disabled` stops the setup.

### Removed

- The source of the `yodaStruct -c conf.yml` driver, which no build compiled,
  and its YAML configurations under `example_lua/` and `lua_inputs/`. Each
  directory under `example_lua/` has a `script.lua` or `script.fnl` that runs
  the same workflow with `require("dseams")`.

### Fixed

- The build commands of the README and the manual leave out
  `--wrap-mode=nofallback`. With that flag the setup stopped when rgsafemath
  was not installed.
- `selectEdgeAtomsInRingsWithinSlice` and
  `selectAtomsInSliceWithRingEdgeAtoms` select the molecules in the slice and the
  rings that have an oxygen in it. A selected ring also brought in the rings that
  share an oxygen with it, and those the next ones, when the shared oxygen came
  later in the file.


## [2.19.0] - 2026-12-19

### Changed

- Lua and Fennel builds use the engine's rgsafemath backend by default.
  The parent wrap pins 0.9.0, and the Meson option `with_rgsafemath`
  controls the engine and checks the selected build.
- Meson and Nix use seams-core `bdb4223e9639a2067e8688e9e66d5bb597ae20bd` for
  compensated and reproducible bond correlations.
- Nix supplies rgsafemath 0.9.0 and LinkCell 0.8.7 with their locked Cargo
  dependencies and enables the arithmetic backend in offline builds.


## [2.18.8] - 2026-12-19

### Changed

- Pin `seams-core` v2.18.8 (with `rgsafemath` v0.8.0 and `linkcell` v0.8.7) in the Meson wrap and Nix flake lock.


## [2.18.7] - 2026-12-19

### Changed

- Pin `seams-core` v2.18.7 (with `rgsafemath` v0.7.0 and cross-arch double-double ring sums), guard the Meson `lua.h` header probe with `has_header`, and add a fresh-process `dseams_ozaki_repro` test exercising `SEAMS_PRODUCT=ozaki-ii` and `SEAMS_SUM=repro`.


## [2.18.5] - 2026-12-18

### Changed

- Pin `seams-core` v2.18.5 (C ABI PLT interposition fix, updated `capi_sections`, and docs route mirroring) alongside `rgsafemath` v0.6.0 and `linkcell` v0.8.6.


## [2.18.4] - 2026-12-17


### Changed

- Pin `seams-core` v2.18.4 (with optional `rgsafemath` v0.6.0 backend and `linkcell` v0.8.6), refresh the Nix `linkcell` vendor hash, and guard optional `linkcell-*.patch` copying in CI.


## [2.18.3] - 2026-12-17

### Added

- Expose `site::guestOccupancyBoth` and `site::shellRings` occupancy bindings in Lua (`lua/dseams.lua`, `src/lua_api.cpp`), verified against `seams-core` v2.18.3.

### Changed

- Pin `seams-core` wrap and Nix flake input to `v2.18.3`.

## [2.18.2] - 2026-12-17


### Changed

- Pin `seams-core` v2.18.2 (optional `rgsafemath` v0.5.3 compensated/Ozaki-II/reproducible backend, `linkcell` v0.8.6, and upstream structure-reader guards) and harmonize TurtleTech repository standards.


## [2.16.4] - 2026-12-08

### Changed

- Added `context7.json`, `robots.txt` Content-Signal, and synchronized `seams-core` lockstep to `v2.16.4`.


## [2.16.3] - 2026-12-05

### Added

- Expose certified periodic Voronoi volumes, surface areas, image-resolved faces
  and vertices through the native Lua and Fennel interfaces.
- Expose directed hydrogen-bond geometry with persistent atom IDs and
  native streaming lifetime curves in Lua and Fennel.


## [2.16.2] - 2026-12-05

### Changed

- Build the Lua and Fennel bindings against the d-SEAMS 2.16.2 engine.


## [2.16.1] - 2026-12-03


### Added

- Show how to count unique hydrogen-bonded water pairs from the Lua adjacency table.
- Teach radial distributions, running coordination, and number density in Lua and Fennel.

### Fixed

- State the minimum-image convention and the slab-density units in the Lua and Fennel tutorial.


## [2.16.0] - 2026-12-02

### Changed

- Build the Lua and Fennel module with the matching d-SEAMS engine and its periodic Voronoi implementation.


## [2.15.0] - 2026-11-30

### Changed

- Build the Lua and Fennel module with seams-core 2.15.0.

### Fixed

- Load the bundled Linkcell library from staged macOS installs and LuaRocks trees.


## [2.14.2] - 2026-11-24

### Added

- `dseams.has_chemfiles` and `dseams.has_readcon` report whether this build can read PDB, GRO, and DCD files through chemfiles and `.con` files through readcon-core.
- `dseams.read` reads `input/readers/water.dcd`, a two-atom trajectory written by chemfiles.
- `luarocks make rockspec` builds `dseams_core` for the Lua version LuaRocks installs for, installs `dseams`, `yoda`, and their Fennel sources where `require` finds them, and pulls in `fennel >= 1.5.3, < 2.0`.

### Changed

- CHANGELOG.md follows Keep a Changelog. Unreleased notes are
  changelog.d fragments assembled by towncrier.
- Engine wrap and flake lock follow seams-core 67628524 (v2.10.0 plus ice XXI).
- Engine wrap follows seams-core 91235ec1 (CHILL+ device-safe target loops).
- Engine wrap follows seams-core bdc9b74 (RDF MIC-once and ice XXI fingerprint).
- Engine wrap follows seams-core eb1a4985 (j815 leftover batch).
- Engine wrap follows seams-core fa1c8a73 (audit UB and IRA residual).
- The Lua and Fennel package builds against seams-core 2.14.2 and includes Linkcell 0.6.0 in the native build.

### Fixed

- The Nix flake uses Nixpkgs 26.05 on Intel macOS.
- `dseams.has_chemfiles` and `dseams.has_readcon` follow the macros on the linked seams-core, including a readcon-core wrap when no system library is installed.


## 2.10.0 (2026-09-06)

- Engine pinned at seams-core v2.10.0: F4 and Zeron q12, water-type CHILL, incomplete cages, TUM offload.


## 2.9.1 (2026-09-02)

- Engine pinned at seams-core v2.9.2: threaded cell-list neighbour lists.

## [2.9.0] - 2026-09-02

### Added

- `cages_by_signature` on the compiled and library API: closed polyhedra by ring-size census.
- Engine pinned at seams-core v2.9.0.
- `dseams.cages_by_signature` and `core.findBySignature`: closed polyhedra from a ring-size census (`sodalite`, `4:6,6:8`; named `hc` / `ddc` through the TUM finders). Engine wrap and flake input follow seams-core `884bed86`.
- `classifyTopology` and `dseams.classify_topology` take a sequence of library texts at different hop counts and name each atom by the deepest that knows it; the result carries `depth`.
- `guestOccupancy`, `periodicCentroid` and `dseams.guest_occupancy`: guests placed in enumerated cages by the periodic centroid of each cage.
- `ionEnvironment` lists each ion's shell `members`; `shellRingCensus` and `dseams.shell_ring_census` count the rings through a shell by size.
- Engine pinned past v2.8.0 for `topo::matchLibraries`, `site::guestOccupancy` and `site::shellRingCensus`. `dseams.read` has no region and calls `readLammpsTrjO` (keeps every atom of the type, sets `inSlice`). A dump slice that shrinks `nop` is `dseams.core.readLammpsTrjreduced`. An axis with `lo == hi` is unconstrained.

## [2.8.1] - 2026-09-02

### Changed

- Engine wrap and flake input pinned at seams-core v2.8.0; the 2.8.0 tag carried an empty revision.

## [2.8.0] - 2026-09-02

### Added

- `topologyFingerprint`, `localTopologyKey`, `topologyLibrary`, `classifyTopology` and `ionEnvironment` on the compiled surface; `dseams.fingerprint`, `dseams.topology_library`, `dseams.classify_topology`, `dseams.ion_environment` and `dseams.cages({complete = true})` in the library API; `example_lua/library/topology.lua` as a meson test.
- Lua API reference rewritten for the by-value getters, the completion argument and named keys on every table.
- Engine pinned at seams-core v2.8.0 with readcon-core v0.14.10.

## [2.7.0] - 2026-09-02

### Added

- `seededCageAffiliation` takes an optional fifth argument that turns on the engine's ring completion (fill the last vertex of a six-ring whose other vertices carry a label).
- Nested-table getters (`bondNetworkByIndex`, `getPrimitiveRings`, `prismAnalysis`, `bulkRingNumberAnalysis`) take their arguments by value, so Lua tables passed straight from the helpers no longer crash the binding; `example_lua/library/legacy_chain.lua` exercises the chain.
- Engine pinned at seams-core v2.7.0.

## [2.6.0] - 2026-08-17

### Changed

- `subprojects/seams-core.wrap` is `v2.6.0`.

## [2.5.0] - 2026-08-16

### Changed

- `subprojects/seams-core.wrap` is `v2.5.0`. `calcRunningCN` binds `rdf::runningCN` (`{r, cn}`, `rhoJ = nJ / volume`). Ice-score `--family`, `seams cn --ions`, `seams pairs`, `seams domains`, and `seams density-z` live on the engine CLI.

## [2.4.1] - 2026-08-16

### Changed

- `subprojects/seams-core.wrap` stays `v2.4.0`. `calcRDF3D` binds `rdf::partialRdf`. `calcCN` / `dseams.cn` bind `rdf::coordinationNumber`. `neighListPair`, `parseSiteSpec`, `SiteTable`, `ionCloud`, `getHbondNetworkFromDonors`, and `donatedHydrogenBond` are on `dseams.core`. The Meson build writes a `lua.hpp` from the pkg-config 5.3/5.4 headers so sol does not pick a distro 5.5 `lua.hpp`.

## [2.4.0] - 2026-08-16

### Changed

- `subprojects/seams-core.wrap` is `v2.4.0`. Lua still has `neighListO`, `populateHbonds` / `populateHbondsWithInputClouds` (`getHbondNetwork` / `getHbondNetworkFromClouds`), and `calcRDF` (`rdf2D`). This library does not bind `site::`, `rdf::`, or `populateHbondsFromDonors`.

## [2.3.1] - 2026-08-16

### Changed

- `subprojects/seams-core.wrap` is `v2.3.1`. Remaining cutoff builders on the engine use vesin.

## [2.3.0] - 2026-08-16

### Changed

- `subprojects/seams-core.wrap` is `v2.3.0`. `require("dseams")` applies the engine twelve-factor table when the header is present. The docs mark is the hexagonal ice cage with a primitive ring, as SVG.

## [2.2.5] - 2026-08-15

### Changed

- `subprojects/seams-core.wrap` is `v2.2.5` (linkcell v0.2.4). `dseams.knn` is unchanged.

## [2.2.4] - 2026-08-15

### Changed

- `subprojects/seams-core.wrap` is `v2.2.4` (linked-cell k-nearest). `dseams.knn` is unchanged. The compiled-registration page is Doxygen of `lua_api.hpp`, not a hand list.

## [2.2.2]

### Changed

- Shibuya docs from `docs/orgmode/`. The Lua surface is documented there. The compiled-registration page is Doxygen of `lua_api.hpp`.

## [2.2.1] - 2026-08-15

### Changed

- Flake-based Nix package for the `dseams` Lua library.

## [2.2.0] - 2026-08-15

### Changed

- This repository is the Lua/Fennel **library** `dseams` (`luadseams`). `require("dseams")` loads Lua helpers on `dseams_core`. There is no `yodaStruct` executable. The engine CLI is `seams` in seams-core.

## [2.1.0] - 2026-08-15

### Changed

- `require("yoda")` and `(require :yoda-fnl)` are the table-first helpers: `read`, `neighbors`, `knn`, `chill_plus` / `chill-plus`, `cages`. Suffix dispatch covers LAMMPS, XYZ, `.con`, and chemfiles formats when linked. `getIceTypePlusNoPrint` is registered so CHILL+ does not write a file.

## [2.0.1] - 2026-08-15

### Changed

- `prismAnalysis` takes `atomID` by reference so later frames keep the first-frame ID.
- `templates/{hc,ddc}.xyz` and the selection/clathrate example dumps ship in this tree.
- `shellSeparation` is registered. Fennel installs with the binary.

## [2.0.0] - 2026-08-15

### Changed

- First release of the `yodaStruct` CLI as its own repository. Lua and Fennel front end for the d-SEAMS C++ engine. Fennel 1.5.3 is vendored for `.fnl` scripts. The engine is [seams-core](https://github.com/d-SEAMS/seams-core). Python is [PydSEAMSlib](https://github.com/d-SEAMS/PydSEAMSlib).
