# 07 — Worker report template

Every Codex session ends each round with this report as **plain text**. Paste it into the planning chat unchanged. Leave no field blank: write `none` or `n/a`.

```
=== TIDEWATCH WORKER REPORT ===
Session: CODEX <1|2|3>
Date (local, ISO): 
Contract version used: 0.1.0
Task IDs: 
Branch: 
Start revision (base SHA or snapshot name): 
Result revision (head SHA or snapshot name): 
Changed paths (one per line, A/M/D):
  
Ownership check: command + result (`lune run tools/check_ownership <base> <head> --as cN`)

Patch or inspectable files: <link to branch/PR, or "zip: c<k>_<task>_<date>_r<n>.zip" with MANIFEST.txt>

Checks run (exact commands, in order):
  1. 
Results (expected vs actual, one line per check):
  - <test id or command>: expected <...> | actual <...> | PASS/FAIL
Logs (relevant excerpts only, ≤ 40 lines):

Studio / runtime evidence:
  - Ran in Studio: yes/no   (if no: everything runtime is UNVERIFIED)
  - Recording(s): <file names> (motion: 15–30 s, side-on + overhead)
  - Screenshots: 
  - Two-client observations (networking tasks): client A … / client B …
  - Profiler output (performance tasks): hardware, graphics level, duration, repeats, p50/p95/p99, memory, server tick, network
Manual Studio procedure for anything not run (numbered steps + expected observation per step):

Untested items: 
Blockers (what, who can unblock, smallest next step): 
Interface questions or proposed contract changes (never edit Contracts unless you are Codex 1 with planner approval): 
Handoff notes for other sessions: 
Next task I would take (do not start until the planner says so): 
=== END REPORT ===
```

The planner returns, per task: **PASS**, **NEEDS FIXES** (with a correction prompt), **BLOCKED** (with the unblocking action) or **UNVERIFIED** (with the smallest check that resolves it).
