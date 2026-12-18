#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="114"
SKILL_SLUG="tst-race-condition-concurrency-bugs"
REPO_URL="https://github.com/vbc-official/tst-race-condition-concurrency-bugs.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Shared Resource" "State, DB row, cache key, file, or UI store mutated concurrently."
  printf '  - %s: %s\n' "Concurrency Model" "Event loop async/await, worker threads, multi-process workers, or DB isolation level."
  printf '  - %s: %s\n' "Observed Anomaly" "Duplicate records, negative balance, deadlock error, or stale overwrite."
  printf '  - %s: %s\n' "Runtime Tools" "Go `-race`, ThreadSanitizer, Postgres `pg_stat_activity`, or parallel test harness."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Timeline diagram or explanation of the exact interleaving bug."
  printf '%s\n' "2. [ ] Parallel stress test reproducing the race before the fix and passing consistently after."
  printf '%s\n' "3. [ ] Atomic DB/lock/cancellation fix with canonical lock ordering."
  printf '%s\n' "4. [ ] Verification that no external I/O occurs inside critical lock sections."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Identify the Interleaving Window"
  printf '   - %s\n' "Trace the exact read-modify-write or check-then-act sequence across async `await` points or thread boundaries."
  printf '   - %s\n' "Write down the two-actor timeline showing how Actor A and Actor B interleave to corrupt state."
  printf '%s\n' "2. Build a Deterministic Concurrency Reproducer"
  printf '   - %s\n' "Write a test firing N concurrent calls (`Promise.all`, `asyncio.gather`, or barrier-synchronized threads) against the target."
  printf '   - %s\n' "Run under race detectors (`go test -race`, TSAN) or repeat loops until the race reproduces reliably."
  printf '%s\n' "3. Apply the Appropriate Synchronization Primitive"
  printf '   - %s\n' "For DB state: use atomic conditional updates (`UPDATE ... SET stock = stock - 1 WHERE stock >= 1`), `SELECT FOR UPDATE`, or unique keys."
  printf '   - %s\n' "For UI/async requests: attach `AbortController` or a request-generation counter so stale responses are ignored."
  printf '%s\n' "4. Check Deadlock and Lock-Ordering Safety"
  printf '   - %s\n' "Ensure multiple locks or rows are always acquired in a strict canonical order (e.g., sorted by primary key ID)."
  printf '   - %s\n' "Keep lock/transaction scopes minimal and never perform slow external HTTP calls while holding a DB lock."
  printf '%s\n' "5. Stress-Test the Fix Under Contention"
  printf '   - %s\n' "Re-run the parallel contention test across 50-100 iterations and verify invariants (e.g., total balance conserved, zero duplicates)."
  printf '   - %s\n' "Confirm zero deadlocks or timeout regressions under load."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "No Sleep Fixes: Delays mask races; only atomic operations, locks, or single-writer queues fix them."
  printf '  * %s\n' "Canonical Lock Order: Always lock resources in ascending ID order to prevent AB-BA deadlocks."
  printf '  * %s\n' "No I/O Under Lock: Release DB transactions/locks before calling third-party APIs."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
