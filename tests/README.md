# Upstream jq conformance

Run from the repository root on x86-64 Linux with Python 3.10+, GNU Make, tar,
curl, sha256sum and a Hirsel compiler. Set HIRSEL to its path if needed.

- `make upstream` verifies the two source archives and both Linux distributions
  against [pinned hashes](upstream.sha256) before using them.
- `make values` passes hjq to the [kjq conformance runner](https://github.com/kovalang-org/kjq/blob/c1f2f1859c15979fc8193bcdf9fef9bfb0025665/tools/conformance).
  It runs all 879 cases from all seven [jq 1.8.2 test files](https://github.com/jqlang/jq/tree/34f7186b86743a083a589741b6cea95293524108/tests)
  with the original modules. It compares JSON value streams, ignoring key order
  and formatting and parsing numbers as floats. A rejected filter must exit 3.
- `make strict` also checks output bytes, status and diagnostics and runs
  shtest and utf8test. Each shell script counts once and may stop early.
- `make compare` runs both modes against jq 1.8.2, kjq 0.1.1 and the local
  release build of hjq. It prints six totals and keeps each failing case
  identifier under `target/results`. It exits nonzero for any discrepancy,
  including a peer failure or a missing case. No known failures are waived.

The runner exercises CLI behavior. The C fuzz harnesses in the upstream tree
target libjq internals and are outside this comparison.
