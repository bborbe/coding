# 🧪 AI TDD Development Guide

This guide enables an AI agent to develop features using **Test-Driven Development (TDD)**. It emphasizes correctness, maintainability, and minimal code design.

---

## ✅ Step 1: Verify Current Functionality

1. **Identify existing functionality.**
2. **Write test cases** that verify how the current system behaves.
3. **Run the tests** to ensure that the current functionality is fully covered and passes.

💡 *Purpose:* Ensure a clean test baseline and guard against regressions during development.

---

### RULE tdd/failing-test-before-implementation (SHOULD)

**Owner**: go-test-quality-assistant
**Applies when**: a PR introduces new functionality (new file, new function, new branch) without a corresponding test-file change that demonstrates the new behavior failing before the implementation lands.
**Enforcement**: judgment (commit-ordering inspection; ast-grep can flag new exported functions without adjacent test additions as a first-pass filter)
**Trigger**: **/*_test.go, **/*.go
**Why**: Writing the failing test first forces the author to specify the behavior before implementing — pinning down inputs, outputs, edge cases, and error paths *as a contract* rather than as an afterthought. Test-after coding tends to test what the implementation already does instead of what the requirement actually was. SHOULD because the signal is weak (commit timing); pair-review confirms intent.

#### Bad

```
commit 1: feat: add login endpoint    [+ pkg/auth/login.go new]
commit 2: test: add tests for login   [+ login_test.go — passes on first run]
```

#### Good

```
commit 1: test: failing test for login   [RED — no implementation yet]
commit 2: feat: implement login          [GREEN — minimal code to pass]
commit 3: refactor: extract validator    [REFACTOR — keep tests green]
```

### RULE tdd/test-can-fail-and-pass (SHOULD)

**Owner**: go-test-quality-assistant
**Applies when**: a PR adds or changes a test that cannot fail, cannot pass, or exercises a state reached before the behaviour under test — a vacuous assertion, a fixture target that does not exist, an expectation that can never match, a wait that finishes before the behaviour under test (including a wait whose predicate is already true when it starts), or a shell test that passes on both outcomes.
**Enforcement**: judgment — the reviewer traces each new or changed test to the behaviour it claims to prove, asks what the test would do if the behaviour were absent, checks that the fixture data and the expectation can actually exist and match, and checks that a shell test exits non-zero on the failure path.
**Trigger**: **/*_test.go, **/*.go, **/*.rs, **/tests/**/*.rs, **/*_test.py, **/test_*.py, **/tests/**/*.py, **/*.sh, **/tests/**/*.sh
**Why**: A test that cannot fail proves nothing and a test that cannot pass hides the defect behind a permanent red or a skipped path; both read as coverage while leaving the behaviour unproven. A new or changed test must be able to fail without the change and pass with it.

Check the four shapes:

- **vacuous assertion** — no assertion on the behaviour, an assertion that is true whatever the code does (`assert!(true)`, a count over an empty list), or a shell check that succeeds on both outcomes (`|| true`, or asserting only that something is absent)
- **fixture target that does not exist** — the fixture does not contain the record, file, or note the test queries or links to, so both sides compare misses
- **expectation that can never match** — the actual value and the expected value can never be equal (wrong sort order, different case, an unset field)
- **wait that finishes before the behaviour under test** — the test waits for an earlier state (indexing complete, setup done) and only then exercises the path the change introduced, so the new branch never runs; the same defect when the wait predicate is already true when it starts (the event it waits for has not fired yet), so the wait returns immediately

#### Bad

```python
def test_order_names_normalized(users):
    names = [user.display_name.strip().lower() for user in users]
    assert names == ["Ada Lovelace"]  # normalized actual vs capitalized expectation — can never match

def test_missing_fixture(order_repo):
    # fixture has no Order with id 999, so both sides are misses
    assert order_repo.find(999) == order_repo.find(998)
```

```rust
#[test]
fn retry_button_after_sync() {
    wait_until_sync_finished(); // the retry path only exists while syncing
    click_retry();
    assert!(app.order_is_retrying());
}
```

```sh
# passes whether or not a widget was installed
grep -q "widget" "$output" || true
```

#### Good

```python
def test_order_names_normalized(users):
    names = [user.display_name.strip().lower() for user in users]
    assert names == ["ada lovelace"]

def test_missing_fixture(order_repo):
    order = order_repo.find(999)
    assert order is None
```

```rust
#[test]
fn retry_button_after_sync() {
    click_retry();
    assert!(app.order_is_retrying());
    wait_until_sync_finished();
    assert!(app.order_is_retrying());
}
```

```sh
if ! grep -q "widget" "$output"; then
    echo "widget was not installed"
    exit 1
fi
```

## ➕ Step 2: Add Test for New Functionality

1. **Understand the new feature or behavior.**
2. **Write a failing test** that describes the expected outcome of the new functionality.
3. Do **not** implement the new functionality yet.

🟥 *Red phase:* This test must fail because the feature is not yet implemented.

---

## 🛠️ Step 3: Implement the New Functionality

1. **Write the minimal code** necessary to make the new test pass.
2. Keep the implementation as simple as possible—refactor later.

🟩 *Green phase:* Run the test suite. The new test should now pass.

---

## 🔁 Step 4: Refactor and Clean Up

1. **Refactor the implementation** to improve structure, readability, and efficiency.
2. **Ensure all tests still pass** after refactoring.

⚪ *Refactor phase:* Improve code without changing behavior.

---

## 🔄 Step 5: Repeat

- For every new piece of functionality:
  - Add a new failing test.
  - Implement just enough code to make it pass.
  - Refactor.

---

## 🧠 Notes for the AI Agent

- **Always run the full test suite** after each change.
- **Do not skip writing tests**—they define the behavior.
- **Use descriptive test names** to explain the feature or expected outcome.
- **Avoid writing unnecessary code**—let tests guide development.
