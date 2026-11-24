# hardware-gates-nv

A board is sent to a manufacturer only after it passes its checks. This package runs KiCad's electrical rules check and design rules check on a project, reads their reports, and answers pass or the violations with the sheet or the board position of each. It then runs the exports a revision needs, and writes a manifest of the files with their hashes, so that a later run can tell whether the outputs are those of the design that is checked in.

The gates read and report. They never edit the schematic, the board or the project settings, and they never waive a violation: a waiver is a line in the project's own policy file, with its reason, or an exclusion the person made in KiCad.

## Install

```
novo pkg add hardware-gates-nv
```

The package starts `kicad-cli` of KiCad 8, 9 or 10, installed on the path or as the Flatpak `org.kicad.KiCad`. It has no dependency.

## Example

```novo
use std.env
use hgcli
use hgrun

fn main() [io, fs]
    let args = env.args()
    match hgcli.locate()
        Err(e) => println(e.message())
        Ok(k)  =>
            match hgrun.run(args[1], args[2], k)
                Err(e) => println(e.message())
                Ok(g)  =>
                    for line in hgrun.lines(g)
                        println(line)
                    for problem in hgrun.verify(args[1], args[2])
                        println("verify: ${problem}")
```

Run on the fixture `tests/fixtures/bad_erc`, a schematic with open pins, it prints `revision rev-A: FAIL (kicad-cli 10.0.8)` and then, for the electrical rules, one line for each of the six open pins:

```
erc: FAIL: 6 error(s), 9 warning(s), 0 accepted, 0 excluded, 0 ignored, of 15
  error    mini.kicad_sch sheet / (100, 96.19) mm: Pin not connected [pin_not_connected]: Symbol R1 Pin 1 [Passive, Line]
```

`verify` then answers `the gates of revision rev-A did not pass`.

## The layout of a project

```
<root>/hardware/gates.toml            the policy (optional)
<root>/hardware/<name>.kicad_sch      the schematic
<root>/hardware/<name>.kicad_pcb      the board
<root>/hardware/fab/<rev>/            everything a run of revision <rev> writes
    erc.json, drc.json                the reports as KiCad wrote them
    gerber/                           Gerbers, drill files, drill map
    pos.csv, bom.csv                  positions and bill of materials
    schematic.pdf, board.step
    manifest.json                     the files above with their SHA-256
    gates.json, gates.txt             the verdicts, for a program and for a person
```

A run deletes what an earlier run of the same revision wrote, so a layer that is gone leaves no file behind. A project with no schematic skips the electrical rules, the bill of materials and the PDF. A design whose sheets sit beside the top one in `hardware/` is checked by the schematic that has the board's name; the policy's `[project] schematic` overrides it.

## The policy file

`hardware/gates.toml` says what counts as a failure. Every key is optional.

```toml
[project]
schematic = "board.kicad_sch"      # else the one .kicad_sch of hardware/
board     = "board.kicad_pcb"

[gates]
warnings = "error"                 # what a KiCad warning counts as: error, warning (default) or ignore
parity   = "error"                 # what a difference between schematic and board counts as (default error)

[severity.drc]
silk_overlap = "ignore"            # a rule by name

[[accept]]                         # one violation the person has looked at
tool   = "drc"
type   = "copper_edge_clearance"
item   = "J2"                      # optional: the text occurs in the description or an item's
reason = "the connector's pads reach the edge on purpose"

[bom]
part_field = "LCSC"                # the symbol field that holds the manufacturer's part number

[exports]
step = "optional"                  # a failed STEP export does not fail the gates (default required)

[do_not_place]                     # parts with no part number that are left out on purpose, each with its reason
U1 = "the module is soldered by hand"
```

The file is read by `hgtoml`, which takes the forms of TOML above and nothing else: tables, arrays of tables, and keys whose values are double-quoted strings or `true` and `false`. Anything more is refused with its line and column. An `[[accept]]` with no reason is refused. An accepted violation does not fail a gate and is listed with its reason in every report. A rule set to `ignore` is only counted.

KiCad 10.0.8 writes the exclusions the person made in the editor into its reports as ordinary violations, and keeps them in the project file under `board.design_settings.drc_exclusions` as pairs of a key `rule|x|y|uuid|uuid` and a comment. The gates read that list and match an exclusion to a violation by the rule and the uuids of its first two items. The violation is then counted as excluded and listed with the person's comment, and it does not fail. The format of an ERC exclusion in the project file is not known, since the KiCad 10 demo projects hold none, so ERC violations are never matched.

## The exports

Every flag was read in the output of `--help` of kicad-cli 10.0.8, and a gate passes only the flags the installed release lists.

| Export | Command |
| --- | --- |
| Gerbers | `pcb export gerbers -o DIR/ -l LAYERS --subtract-soldermask --use-drill-file-origin BOARD` |
| Drill files and map | `pcb export drill -o DIR/ --format excellon --drill-origin plot --excellon-zeros-format decimal --excellon-oval-format alternate -u mm --generate-map --map-format pdf BOARD` |
| Positions | `pcb export pos -o FILE --side both --format csv --units mm --use-drill-file-origin BOARD` |
| Bill of materials | `sch export bom -o FILE --fields 'Reference,Value,Footprint,PART,${QUANTITY},${DNP}' --labels 'Designator,Comment,Footprint,PART,Quantity,DNP' --group-by 'Value,Footprint,PART,${DNP}' --sort-field Reference --ref-range-delimiter '' SCHEMATIC` |
| Schematic PDF | `sch export pdf -o FILE SCHEMATIC` |
| Board STEP | `pcb export step -f -o FILE BOARD` |

The layers are the copper layers the board declares, then `F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts`. The Gerber options and the drill options are those of JLCPCB's article on KiCad 8 (Protel file names, which are KiCad's default; soldermask subtracted from silkscreen; alternate oval mode; millimetres; decimal zeros). Every file is written relative to the board's auxiliary axis origin, the way the Fabrication Toolkit writes them: the Gerbers (`--use-drill-file-origin`), the drill files (`--drill-origin plot`) and the positions (`--use-drill-file-origin`). A placement file made from them must use the same origin; a first order at JLCPCB with Gerbers at the page origin and a placement file at the auxiliary origin drew every part about 12 mm off. A board with no auxiliary origin has it at the page origin. The bill of materials has one line for each group of parts, with every designator named: the empty `--ref-range-delimiter` stops KiCad from writing `C2-C4`.

The export commands document no exit codes, so an export passes only when the command exits with 0, every file it should have written exists and is not empty, and no file is older than the board it was made from. A STEP export names the 3D models KiCad did not find, and the count is in the report.

## What is not verified

- The gates were run on kicad-cli 10.0.8 only. The flags of 8 and 9 are the ones the gates look up in the installed `--help`; a release that lacks one fails the export and names the flag.
- Whether JLCPCB takes the PTH and NPTH holes in one drill file, as the article's steps produce, was not read on a JLCPCB page.
- The `exclusion` severity of a violation never appeared in a report; the reader handles it and counts it as an exclusion.
- An ERC exclusion in a project file (see above).
- A Gerber file holds its creation date and a STEP file a timestamp, so two runs do not write identical outputs. `gates.json` and `bom.csv` are identical.
- A board whose 3D models are VRML files fails the STEP export (kicad-cli 10.0.8: "Cannot use VRML models when exporting to non-mesh formats"), as the KiCad demo `pic_programmer` does. A STEP file is not an input of a fabrication order, so `[exports] step = "optional"` keeps that failure from failing the gates; the report still lists it.
- The ERC and the DRC need the project's libraries. A Flatpak without the project's library tables reports `lib_footprint_issues` and `lib_symbol_issues` as warnings, and the policy can ignore them.

## Tests

```bash
novo test tests/hg_report_tests.nv      # the recorded reports of kicad-cli 10.0.8
novo test tests/hg_toml_tests.nv        # the subset of TOML a policy is written in
novo test tests/hg_policy_tests.nv      # the policy file and its levels
novo test tests/hg_judge_tests.nv       # verdicts, acceptances, exclusions
novo test tests/hg_cli_tests.nv         # finding kicad-cli, quoting, releases
novo test tests/hg_manifest_tests.nv    # the manifest and what verify says
novo test tests/hg_fake_tests.nv        # a stand-in kicad-cli that misbehaves on request
novo test tests/hg_run_tests.nv         # the gates and exports against a real kicad-cli, skipped without it
bash tests/coverage.sh                  # line coverage over src/, merged across the suites
```

## Licence

Apache-2.0. See `LICENSE`.
