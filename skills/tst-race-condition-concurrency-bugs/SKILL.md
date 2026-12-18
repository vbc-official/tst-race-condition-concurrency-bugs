---
name: tst-race-condition-concurrency-bugs
description: >-
  Use when: Tests or production endpoints fail intermittently under concurrent requests, double-clicks, or parallel workers. Diagnoses and resolves race conditions, TOCTOU bugs, deadlocks, and out-of-order async updates using concurrency stress tests, race detectors, atomic operations, and proper locking. Produces: Timeline diagram or explanation of the exact interleaving bug. | Kích hoạt khi cần: Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ - Phát hiện và xử lý triệt để race condition, lỗi TOCTOU, deadlock và cập nhật bất đồng bộ sai thứ tự bằng stress test, race detector, thao tác nguyên tử và khóa hợp lý..
---

# Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs (Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Testing, Debugging & Quality | **Repository:** `vbc-official/tst-race-condition-concurrency-bugs`
> **VI Summary:** Phát hiện và xử lý triệt để race condition, lỗi TOCTOU, deadlock và cập nhật bất đồng bộ sai thứ tự bằng stress test, race detector, thao tác nguyên tử và khóa hợp lý.

## 1. When to Use / Khi nào kích hoạt
- Tests or production endpoints fail intermittently under concurrent requests, double-clicks, or parallel workers.
- Database balances, counters, or inventory counts drift due to lost updates or check-then-act races.
- Async UI state or promise chains render stale responses when an earlier request resolves after a newer one.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Never fix a race condition by adding arbitrary `sleep()` delays; eliminate the shared mutable state or serialize access properly.
- Protect check-then-act (TOCTOU) operations with database transactions, atomic `UPDATE ... WHERE`, unique constraints, or advisory locks.
- In UI/async clients, cancel superseded requests (`AbortController`) or discard stale responses via monotonic sequence tokens.
- Verify concurrency fixes with deterministic stress tests (parallel `Promise.all` / goroutines / threads) and race detectors.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Shared Resource** | State, DB row, cache key, file, or UI store mutated concurrently. |
| **Concurrency Model** | Event loop async/await, worker threads, multi-process workers, or DB isolation level. |
| **Observed Anomaly** | Duplicate records, negative balance, deadlock error, or stale overwrite. |
| **Runtime Tools** | Go `-race`, ThreadSanitizer, Postgres `pg_stat_activity`, or parallel test harness. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Identify the Interleaving Window
  - Trace the exact read-modify-write or check-then-act sequence across async `await` points or thread boundaries.
  - Write down the two-actor timeline showing how Actor A and Actor B interleave to corrupt state.

### Step 2: Build a Deterministic Concurrency Reproducer
  - Write a test firing N concurrent calls (`Promise.all`, `asyncio.gather`, or barrier-synchronized threads) against the target.
  - Run under race detectors (`go test -race`, TSAN) or repeat loops until the race reproduces reliably.

### Step 3: Apply the Appropriate Synchronization Primitive
  - For DB state: use atomic conditional updates (`UPDATE ... SET stock = stock - 1 WHERE stock >= 1`), `SELECT FOR UPDATE`, or unique keys.
  - For UI/async requests: attach `AbortController` or a request-generation counter so stale responses are ignored.

### Step 4: Check Deadlock and Lock-Ordering Safety
  - Ensure multiple locks or rows are always acquired in a strict canonical order (e.g., sorted by primary key ID).
  - Keep lock/transaction scopes minimal and never perform slow external HTTP calls while holding a DB lock.

### Step 5: Stress-Test the Fix Under Contention
  - Re-run the parallel contention test across 50-100 iterations and verify invariants (e.g., total balance conserved, zero duplicates).
  - Confirm zero deadlocks or timeout regressions under load.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- No Sleep Fixes: Delays mask races; only atomic operations, locks, or single-writer queues fix them.
- Canonical Lock Order: Always lock resources in ascending ID order to prevent AB-BA deadlocks.
- No I/O Under Lock: Release DB transactions/locks before calling third-party APIs.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Doing `if (!exists) insert()` in application code without a DB unique constraint, allowing duplicate inserts under parallel requests.
- [!] Using `READ COMMITTED` read-then-write without `FOR UPDATE` or optimistic version checks (`WHERE version = ?`).
- [!] Forgetting to handle `AbortError` cleanly when cancelling superseded `fetch` calls.

### Verification Checklist
- [ ] Timeline diagram or explanation of the exact interleaving bug.
- [ ] Parallel stress test reproducing the race before the fix and passing consistently after.
- [ ] Atomic DB/lock/cancellation fix with canonical lock ordering.
- [ ] Verification that no external I/O occurs inside critical lock sections.
