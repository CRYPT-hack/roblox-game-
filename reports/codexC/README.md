# TIDEWATCH graphics review

[Current combined report](G01-G04.txt) and [G-04-1 checks](G04-1-checks.txt) cover the corrected waterline, zoom and Studio procedures. The tested source is 47a78f0.

[Original four reports](TIDEWATCH-C4-reports.txt) and the [check transcript](TIDEWATCH-C4-checks.txt) cover the P-003 graphics work through ca21c85. The subsequent evidence commit adds only reports and verification helpers. Machine-specific path prefixes and trailing whitespace were removed from the logs.

| Task | Tested revision | Report |
| --- | --- | --- |
| Lighting | 732f80f | [G-01](TIDEWATCH-C4-G-01-report.txt) |
| Quality and pooling | 9199097 | [G-02](TIDEWATCH-C4-G-02-report.txt) |
| Six ship classes and two palettes | 8a8e5ef | [G-03](TIDEWATCH-C4-G-03-report.txt) |
| Ocean and review probes | ca21c85 | [G-04](TIDEWATCH-C4-G-04-report.txt) |
| Waterline correction | 47a78f0 | [G-04-1](G01-G04.txt) |

## Reproduce the checks

Run from the repository root with the project's pinned toolchain, Python 3.10 or newer and Node.js. The original logs refer to helper files outside the checkout. Their repository copies live in this directory.

~~~sh
lune run tools/test
rojo build lab/visual/visual.project.json -o build/VisualLab.rbxl
lune run lab/visual/check_visual
python reports/codexC/verification/client_check.py G-04
python reports/codexC/verification/denied.py
lune run build/denial_check
python assets/visual/Ships/pack.py --check
npm ci --ignore-scripts --prefix reports/codexC/verification/c4validation
node reports/codexC/verification/c4validation/verify.js
python reports/codexC/verification/c4owners.py 206d634 HEAD
~~~

The last command is a separate ownership check against the longest matching prefix in ownership.json. The P-003 shared checker accepts C1 through C3 only.

The extra client checks generate temporary test fixtures under build/. They simulate the missing services, frame deltas and allocation failures. Actual rendering, hardware performance and the live storm waterline test still require Studio. See the [ship import instructions](../../assets/visual/Ships/IMPORT.md) and [Studio review scripts](../../src/tests/studio/render/).
