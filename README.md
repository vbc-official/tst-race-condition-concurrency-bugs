# Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs (Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ)

> **Category / Danh mục:** Testing, Debugging & Quality | **Repository:** `vbc-official/tst-race-condition-concurrency-bugs` | **License:** MIT

- **EN:** Diagnoses and resolves race conditions, TOCTOU bugs, deadlocks, and out-of-order async updates using concurrency stress tests, race detectors, atomic operations, and proper locking.
- **VI:** **Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ** - Phát hiện và xử lý triệt để race condition, lỗi TOCTOU, deadlock và cập nhật bất đồng bộ sai thứ tự bằng stress test, race detector, thao tác nguyên tử và khóa hợp lý.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs** (**Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Tests or production endpoints fail intermittently under concurrent requests, double-clicks, or parallel workers.
- Database balances, counters, or inventory counts drift due to lost updates or check-then-act races.
- Async UI state or promise chains render stale responses when an earlier request resolves after a newer one.

**Sample Prompts (EN / VI):**
- *"Use `tst-race-condition-concurrency-bugs` to execute Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs for my current project."*
- *"Áp dụng skill `tst-race-condition-concurrency-bugs` (Chẩn đoán và sửa lỗi Race Condition, Deadlock và bất đồng bộ) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Never fix a race condition by adding arbitrary `sleep()` delays; eliminate the shared mutable state or serialize access properly.
- Protect check-then-act (TOCTOU) operations with database transactions, atomic `UPDATE ... WHERE`, unique constraints, or advisory locks.
- In UI/async clients, cancel superseded requests (`AbortController`) or discard stale responses via monotonic sequence tokens.
- Verify concurrency fixes with deterministic stress tests (parallel `Promise.all` / goroutines / threads) and race detectors.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Shared Resource** | State, DB row, cache key, file, or UI store mutated concurrently. |
| **Concurrency Model** | Event loop async/await, worker threads, multi-process workers, or DB isolation level. |
| **Observed Anomaly** | Duplicate records, negative balance, deadlock error, or stale overwrite. |
| **Runtime Tools** | Go `-race`, ThreadSanitizer, Postgres `pg_stat_activity`, or parallel test harness. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Shared Resource": "<State, DB row, cache key, file, or UI store muta>",
  "Concurrency Model": "<Event loop async/await, worker threads, multi-pr>",
  "Observed Anomaly": "<Duplicate records, negative balance, deadlock er>",
  "Runtime Tools": "<Go `-race`, ThreadSanitizer, Postgres `pg_stat_a>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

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

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- No Sleep Fixes: Delays mask races; only atomic operations, locks, or single-writer queues fix them.
- Canonical Lock Order: Always lock resources in ascending ID order to prevent AB-BA deadlocks.
- No I/O Under Lock: Release DB transactions/locks before calling third-party APIs.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Doing `if (!exists) insert()` in application code without a DB unique constraint, allowing duplicate inserts under parallel requests.
- [!] Using `READ COMMITTED` read-then-write without `FOR UPDATE` or optimistic version checks (`WHERE version = ?`).
- [!] Forgetting to handle `AbortError` cleanly when cancelling superseded `fetch` calls.

### Verification Checklist
- [ ] Timeline diagram or explanation of the exact interleaving bug.
- [ ] Parallel stress test reproducing the race before the fix and passing consistently after.
- [ ] Atomic DB/lock/cancellation fix with canonical lock ordering.
- [ ] Verification that no external I/O occurs inside critical lock sections.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/tst-race-condition-concurrency-bugs.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\tst-race-condition-concurrency-bugs` (Windows) or `~/.gemini/config/plugins/tst-race-condition-concurrency-bugs` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/tst-race-condition-concurrency-bugs/` into `.agents/skills/tst-race-condition-concurrency-bugs` or `.claude/skills/tst-race-condition-concurrency-bugs`.

### Repository Layout / Cấu trúc tệp
```text
tst-race-condition-concurrency-bugs/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/tst-race-condition-concurrency-bugs/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
