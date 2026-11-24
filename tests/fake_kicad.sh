#!/bin/bash
# A stand-in for kicad-cli, for the tests that cannot wait for the real one
# or must make it misbehave.  FAKE_MODE chooses how:
#
#   ok       write one small file where `-o` says and exit 0
#   fail     print "boom" and exit 2
#   none     exit 0 and write nothing
#   empty    write an empty file
#   old      write a file dated the year 2000
#   models   write the file and name three 3D models that were not found
#   notjson  write "not json" as a report
#   report   write a report with no violations
#   clean    as report, and the drill export writes a drill file too
#   stepfail as clean, but the STEP export exits 2 with KiCad's message
#            about 3D models in VRML
#
# A `--help` answers with every flag the gates look for.
mode="${FAKE_MODE:-ok}"
last="${@: -1}"
if [ "$last" = "--help" ]; then
  echo "Usage: $* --layers --subtract-soldermask --format --drill-origin --excellon-zeros-format --excellon-oval-format --generate-map --map-format --side --units --fields --labels --group-by --sort-field --ref-range-delimiter --use-drill-file-origin"
  exit 0
fi
if [ "$mode" = "fail" ]; then echo "boom"; exit 2; fi
out=""
args=("$@")
for ((i = 0; i < ${#args[@]}; i++)); do
  if [ "${args[$i]}" = "-o" ]; then out="${args[$((i + 1))]}"; fi
done
[ "$mode" = "none" ] && exit 0
if [ "${out: -1}" = "/" ]; then
  mkdir -p "$out"
  f="${out}fake.gtl"
else
  f="$out"
fi
case "$mode" in
  empty) : > "$f" ;;
  notjson) echo "not json" > "$f" ;;
  report|clean|stepfail)
    case "$*" in
      *"export drill"*) if [ "$mode" != "report" ]; then echo data > "${out}fake.drl"; fi ;;&
      *"export step"*) if [ "$mode" = "stepfail" ]; then echo "Cannot use VRML models when exporting to non-mesh formats."; exit 2; fi ;;&
      *erc*) echo '{"source": "s.kicad_sch", "kicad_version": "10.0.8", "sheets": []}' > "$f" ;;
      *) echo '{"source": "b.kicad_pcb", "kicad_version": "10.0.8", "violations": []}' > "$f" ;;
    esac ;;
  *) echo data > "$f" ;;
esac
[ "$mode" = "old" ] && touch -d '2000-01-01' "$f"
if [ "$mode" = "models" ]; then
  echo "Could not add 3D model for R1."
  echo "Could not add 3D model for R2."
  echo "Could not add 3D model for R3."
fi
exit 0
