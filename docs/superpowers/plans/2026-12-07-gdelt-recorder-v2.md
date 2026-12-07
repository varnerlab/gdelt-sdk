# GDELT Recorder v2 Implementation Plan (as built)

**Goal:** Let the GDELT recorder run by itself on a Mac: collect every batch continuously, catch up on missed batches, report its own health, and restart after a crash.

**Architecture:** The existing batch code (`process_zip`, filters, backup cleanup) is kept. A loop around it (`run_recorder`) checks GDELT once a minute and handles every batch after the last finished one. A heartbeat file, a one-copy lock, exit codes that separate "halted" from "crashed", a watchdog script and two macOS launchd jobs follow the pattern of the Bluesky recorder's v2 and of the Kalshi recorder's heartbeat and watchdog (which has no restart).

**Tech stack:** Julia, Downloads, TOML (heartbeat), CodecZlib, MD5, ZipArchives. No new packages.

## Decisions

| Question | Decision | Why |
|---|---|---|
| How often to check GDELT | Every 60 seconds (`poll_seconds`) | The list file is tiny; batches appear about every 15 minutes, so a new one is seen within a minute. |
| How to find missed batches | Every 15-minute slot after `state/last_batch.txt`, using only the batch stamps | The names are predictable. Avoids GDELT's very large master file list and never compares stamps with the Mac's clock (the stamp vs. download time question is still open). |
| Check older batches against a hash? | No: only the newest (the list only covers it). Older ones must be a zip with valid checksums. `md5_verified` is saved in the details file. | The master list would give hashes but is large. Stated openly instead of hidden. |
| Long outage | Fetch at most 672 batches (7 days), record the rest in `missing_batches.txt` | Matches the 7-day backup retention and bounds one catch-up. |
| A batch that keeps failing | 404 on an older batch: 2 cycles. Other problems: 8 cycles. Then give up, record it, move on. No-internet failures are never counted. | One bad batch must not block all later ones, but a loss must never be silent. |
| Changed file layout (every row malformed) | Halt | Every later batch would fail the same way. A person has to change the code. |
| An empty file | Ordinary error, retried then given up | A single odd batch should not stop the recorder for good. |
| Heartbeat format | TOML | No new package. The watchdog reads it with TOML. (Bluesky uses JSON.) |
| Last finished batch | One marker file, independent of filter version | A new filter version starts from the newest batch and does not go back. Going back is a separate, unbuilt tool. |
| Restart behavior | launchd `KeepAlive` on non-zero exit only, 30 s throttle; halts exit 0 | Same as Bluesky v2. Avoids restart loops on problems a restart cannot fix. |

## Review focus (things most likely to go wrong)

1. **How the download library reports a missing file (404).** The code reads the status from the error if there is one, and also checks that an older batch's bytes are a zip file. Not yet seen against the real GDELT.
2. **The batch-name arithmetic across midnight, month ends and off-schedule stamps** (tested with made-up names, not real ones).
3. **A long internet outage followed by catch-up** (tested with a pretend internet; real downloads and timing untested).
4. **Both launchd jobs on the real Mac** (the generated files were only syntax-checked).
5. **Two copies** (tested with a fake process check, and the real check only for the test process).

## Tests (in `test/runtests.jl`)

Existing tests were kept. Changed: a changed file format now raises `FormatChanged`. New tests use a pretend GDELT (`FakeGdelt`) and cover: missing-batch names; first run; catch-up; nothing new; internet down and back with the wait pattern 30/60 seconds; giving up on a 404 batch; too many missed batches; wrong hash; changed format halts; halting conditions; settings; download error classes; heartbeat; one-copy lock; exit codes; `main`; watchdog.
