#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
