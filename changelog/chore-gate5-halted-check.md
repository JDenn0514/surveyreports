# chore: make gate 5 fail when R CMD check halts

**Date**: 2026-12-03
**Branch**: chore/gate5-halted-check

## Changes

- Gate 5 in `.claude/scripts/run-gates.sh` now fails when the check log holds
  `Execution halted`, or when it has no `Status:` line. Before, both cases
  printed PASS with the note "Status line missing — verify log". On
  2026-12-02 the CRAN incoming step timed out reaching CRAN (`archive.rds`,
  60 s), R halted, and the gate still printed PASS.
- Gate 5 now runs the check with `_R_CHECK_CRAN_INCOMING_REMOTE_=false`. The
  check then skips the parts of the CRAN incoming step that download from
  CRAN, so a network timeout cannot halt it. CI does not set this variable,
  so the remote checks still run on each PR.
- Add `^\.git$` to `.Rbuildignore`. In a git worktree, `.git` is a file, not
  a directory. `R CMD build` leaves out `.git` directories on its own, but
  it put the `.git` file in the tarball, and the check reported it as a
  hidden file (a NOTE).

No R source file, roxygen comment, or test file changed.
