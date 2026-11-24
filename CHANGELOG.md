# Changelog

All notable changes to hardware-gates-nv are recorded here. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
package follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html)
with the pre-1.0 rule that a breaking change bumps the MINOR number.

## [0.1.1] — 2026-11-24

### Changed

- The Gerber files, the drill files and the position file are all written relative to the board's auxiliary axis origin (`--use-drill-file-origin` for the Gerbers and the positions, `--drill-origin plot` for the drill files), the way the Fabrication Toolkit writes them. Before, the Gerbers and the drill files were at the page origin, and a placement file made relative to the auxiliary origin did not match them: a first order at JLCPCB drew every part about 12 mm off. A board with no auxiliary origin is unchanged.

### Fixed

- Runs of the Flatpak of KiCad are made one at a time (`flock`), with the home directory and the session of the user when the environment has none, and a run that fails with one of the Flatpak's own random errors (`invalid merge-dirs`, `bwrap: Can't mkdir`) is tried again. Before, two runs at once, or a scrubbed environment, failed at random; a warning printed ahead of the version no longer hides the release.

### Added

- `[do_not_place]` in the policy: parts left out of the order on purpose, each with its reason; one with no reason is refused.

## [0.1.0] — 2026-11-23

### Added

- `hgrun`, the gates of a revision: the electrical rules check, the design rules check with the schematic parity, the exports, the manifest and the reports `gates.json` and `gates.txt`, and `verify`, which says whether a revision directory is still the product of the design checked in.
- `hgpolicy`, the project's severity policy in `hardware/gates.toml`: levels by rule, what a warning and a parity difference count as, and accepted violations that each say why.
- `hgreport`, the JSON reports of `kicad-cli sch erc` and `kicad-cli pcb drc`; `hgproject`, the exclusions of a project file; `hgjudge`, a verdict from a report, a policy and the exclusions.
- `hgexport`, the Gerbers, drill files, positions, bill of materials, schematic PDF and STEP of a revision, with the flags of kicad-cli 10.0.8 looked up in the installed `--help`; `hgmanifest`, the manifest with SHA-256 hashes; `hgcli`, finding and running kicad-cli of release 8 to 10.

- `[exports] step = "optional"` in the policy: a failed STEP export is reported and does not fail the gates.
- A hierarchical design whose sheets sit beside the top schematic in `hardware/` is checked by the schematic that has the board's name.

### Known

- `kicad-cli` of release 10.0.8 is the only one the tests ran.
- A Gerber file and a STEP file hold the time they were made, so their hashes differ between runs.
