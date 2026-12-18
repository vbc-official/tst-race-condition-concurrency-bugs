#!/usr/bin/env python3
"""Python runner and input validator for tst-race-condition-concurrency-bugs."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "114",
  "slug": "tst-race-condition-concurrency-bugs",
  "title": "Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs",
  "description": "Diagnoses and resolves race conditions, TOCTOU bugs, deadlocks, and out-of-order async updates using concurrency stress tests, race detectors, atomic operations, and proper locking.",
  "category": "Testing, Debugging & Quality",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Shared Resource",
      "detail": "State, DB row, cache key, file, or UI store mutated concurrently."
    },
    {
      "field": "Concurrency Model",
      "detail": "Event loop async/await, worker threads, multi-process workers, or DB isolation level."
    },
    {
      "field": "Observed Anomaly",
      "detail": "Duplicate records, negative balance, deadlock error, or stale overwrite."
    },
    {
      "field": "Runtime Tools",
      "detail": "Go `-race`, ThreadSanitizer, Postgres `pg_stat_activity`, or parallel test harness."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Identify the Interleaving Window",
      "actions": [
        "Trace the exact read-modify-write or check-then-act sequence across async `await` points or thread boundaries.",
        "Write down the two-actor timeline showing how Actor A and Actor B interleave to corrupt state."
      ]
    },
    {
      "stepTitle": "Build a Deterministic Concurrency Reproducer",
      "actions": [
        "Write a test firing N concurrent calls (`Promise.all`, `asyncio.gather`, or barrier-synchronized threads) against the target.",
        "Run under race detectors (`go test -race`, TSAN) or repeat loops until the race reproduces reliably."
      ]
    },
    {
      "stepTitle": "Apply the Appropriate Synchronization Primitive",
      "actions": [
        "For DB state: use atomic conditional updates (`UPDATE ... SET stock = stock - 1 WHERE stock >= 1`), `SELECT FOR UPDATE`, or unique keys.",
        "For UI/async requests: attach `AbortController` or a request-generation counter so stale responses are ignored."
      ]
    },
    {
      "stepTitle": "Check Deadlock and Lock-Ordering Safety",
      "actions": [
        "Ensure multiple locks or rows are always acquired in a strict canonical order (e.g., sorted by primary key ID).",
        "Keep lock/transaction scopes minimal and never perform slow external HTTP calls while holding a DB lock."
      ]
    },
    {
      "stepTitle": "Stress-Test the Fix Under Contention",
      "actions": [
        "Re-run the parallel contention test across 50-100 iterations and verify invariants (e.g., total balance conserved, zero duplicates).",
        "Confirm zero deadlocks or timeout regressions under load."
      ]
    }
  ],
  "rules": [
    "No Sleep Fixes: Delays mask races; only atomic operations, locks, or single-writer queues fix them.",
    "Canonical Lock Order: Always lock resources in ascending ID order to prevent AB-BA deadlocks.",
    "No I/O Under Lock: Release DB transactions/locks before calling third-party APIs."
  ],
  "pitfalls": [
    "Doing `if (!exists) insert()` in application code without a DB unique constraint, allowing duplicate inserts under parallel requests.",
    "Using `READ COMMITTED` read-then-write without `FOR UPDATE` or optimistic version checks (`WHERE version = ?`).",
    "Forgetting to handle `AbortError` cleanly when cancelling superseded `fetch` calls."
  ],
  "checklist": [
    "Timeline diagram or explanation of the exact interleaving bug.",
    "Parallel stress test reproducing the race before the fix and passing consistently after.",
    "Atomic DB/lock/cancellation fix with canonical lock ordering.",
    "Verification that no external I/O occurs inside critical lock sections."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
