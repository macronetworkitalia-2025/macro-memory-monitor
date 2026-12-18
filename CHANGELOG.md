# Changelog

## 1.1.0 — November 2026

Release month and version are declared in the recovered source header.
The exact release day and a contemporaneous standalone changelog were not found.
This summary was reconstructed from the source for publication preparation.

- Available RAM classification combines percentage and absolute thresholds.
- Distinguishes idle swap occupancy from measured swap traffic.
- Reads optional PSI and kernel OOM counters, with boot/baseline handling.
- Persists unreported OOM events for retry and uses flock for normal execution.
- Includes dry-run, version reporting and 20 classification self-test cases.

These are capabilities observed in 1.1.0, not claims that each was introduced
in this release. No behavior changes have been made during this preparation.

## Publication preparation — 2026-12-18

- Copied the recovered 1.1.0 script without changing its bytes.
- Prepared a standalone MIT LICENSE and Italian/English README.
- Kept original packages, provenance and internal observations outside the
  proposed public directory. No GitHub publication has been performed.
