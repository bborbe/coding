# Rust Quality Guide

Review rules for Rust code: error and panic handling, ownership and API design, unsafe and FFI soundness, concurrency and UI threading, UI state restoration, input validation, ordering, path confinement, and module and persistence patterns. Mechanical rules are enforced by ast-grep YAML under `rules/rust/`; the remaining rules are judgment-tier. Formatting and lint stay with Cargo tooling (`cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`); this guide adds the review depth those tools do not cover.

## Rules

### RULE rust/errors/no-unwrap-in-fallible-path (MUST)

**Owner**: rust-quality-assistant
**Applies when**: `.unwrap()` or `.expect()` is called on a `Result`/`Option` whose failure is reachable from user input, the filesystem, the network, or another fallible call, rather than an invariant already proven at the call site.
**Enforcement**: judgment — the agent traces the expression's failure path and flags a panic that runtime or untrusted data can reach; an `expect` on a proven invariant (a literal `Some`, a freshly checked index) is not a finding.
**Trigger**: **/*.rs
**Why**: a panic on a fallible path crashes the process or aborts the UI loop and unwinds state with it; propagating the error with `?` and context keeps the failure recoverable and names what was being attempted.

#### Bad

```rust
fn load_config(path: &Path) -> Config {
    let raw = std::fs::read_to_string(path).unwrap();
    serde_json::from_str(&raw).unwrap()
}
```

#### Good

```rust
fn load_config(path: &Path) -> Result<Config, ConfigError> {
    let raw = std::fs::read_to_string(path)
        .map_err(|e| ConfigError::Read { path: path.to_owned(), source: e })?;
    serde_json::from_str(&raw)
        .map_err(|e| ConfigError::Parse { path: path.to_owned(), source: e })
}
```

### RULE rust/ownership/borrow-not-clone (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a function clones a `String`, `Vec`, or other owned value only to pass it to a callee that reads it, copies a large shared value (a big buffer, collection, or document) instead of borrowing it or sharing it behind an `Arc`, or takes `&String` / `&Vec<T>` / `&PathBuf` where `&str` / `&[T]` / `&Path` would do.
**Enforcement**: judgment — the agent checks whether the clone is needed for ownership transfer or whether a borrow or slice satisfies the callee, whether a large shared value is copied rather than borrowed or shared behind `Arc`, and whether the parameter type is the borrow form.
**Trigger**: **/*.rs
**Why**: cloning at the boundary copies data that is only read, and `&String` / `&Vec<T>` force every caller into an owned allocation; copying a large shared value is the same mistake at scale — the copy is paid on every call and silently doubles memory. Borrowing, slicing, or sharing behind an `Arc` makes the call site cheaper and states the ownership intent.

#### Bad

```rust
fn total_price(items: &Vec<OrderItem>) -> u64 {
    items.iter().map(|item| item.price).sum()
}

fn format_label(name: &String) -> String {
    format!("Order: {}", name.clone())
}

fn apply(order: &Order) {
    let items = order.items.clone(); // copies the whole shared collection per call
    process(&items);
}
```

#### Good

```rust
fn total_price(items: &[OrderItem]) -> u64 {
    items.iter().map(|item| item.price).sum()
}

fn format_label(name: &str) -> String {
    format!("Order: {name}")
}

fn apply(order: &Order) {
    process(&order.items);
}
```

### RULE rust/path/preserve-native-path (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a path is rebuilt from a string with `to_string_lossy()` — for example `PathBuf::from(path.to_string_lossy().into_owned())` or `Path::new(path.to_string_lossy().as_ref())`.
**Enforcement**: `rules/rust/preserve-native-path.yml` (mechanical first-pass flags `PathBuf::from` / `Path::new` calls whose arguments contain `to_string_lossy()`).
**Trigger**: **/*.rs
**Why**: `to_string_lossy()` replaces non-UTF-8 bytes with U+FFFD, so the rebuilt path no longer names the same file; keeping the original `Path`/`PathBuf` and borrowing it preserves the exact OS path.

#### Bad

```rust
use std::path::{Path, PathBuf};

fn rebuild(p: &Path) -> PathBuf {
    PathBuf::from(p.to_string_lossy().into_owned())
}

fn borrow_path(p: &Path) -> &Path {
    Path::new(p.to_string_lossy().as_ref())
}
```

#### Good

```rust
use std::path::{Path, PathBuf};

fn keep_native(p: &Path) -> PathBuf {
    p.to_path_buf()
}

fn parent_of(p: &Path) -> Option<&Path> {
    p.parent()
}
```

### RULE rust/process/check-exit-status (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: the `ExitStatus` returned by `Command::status()?` is discarded by an expression statement (`Command::new(...).status()?;` or `let _ = ...status()?;`) without checking `.success()`.
**Enforcement**: `rules/rust/check-exit-status.yml` (mechanical first-pass flags `$CMD.status()?;` and `let _ = $CMD.status()?;` statements).
**Trigger**: **/*.rs
**Why**: `.status()?` only reports whether the command could be spawned; a non-zero exit code is still `Ok(status)`, so discarding the value treats a failed command as success.

#### Bad

```rust
use std::process::Command;

fn run() -> Result<(), Box<dyn std::error::Error>> {
    Command::new("git").status()?;
    Ok(())
}
```

#### Good

```rust
use std::process::Command;

fn run() -> Result<(), Box<dyn std::error::Error>> {
    let status = Command::new("git").status()?;
    if !status.success() {
        return Err("git failed".into());
    }
    Ok(())
}
```

### RULE rust/unsafe/safety-comment-required (MUST)

**Owner**: rust-quality-assistant
**Applies when**: an `unsafe` block, `unsafe fn`, or `unsafe impl` (including `unsafe impl Send` / `unsafe impl Sync`) appears without a `// SAFETY:` comment stating the invariant that makes it sound.
**Enforcement**: judgment — the agent inspects each `unsafe` item for a `// SAFETY:` comment naming the precondition and what upholds it; a comment that only asserts the block is safe is not a justification.
**Trigger**: **/*.rs
**Why**: an unsafe block is a proof obligation; without the stated invariant, a later edit can break soundness silently and undefined behaviour is not caught by tests.

#### Bad

```rust
unsafe fn read_unchecked(bytes: &[u8], index: usize) -> u8 {
    *bytes.get_unchecked(index)
}
```

#### Good

```rust
/// # Safety
/// `index` must be `< bytes.len()`.
unsafe fn read_unchecked(bytes: &[u8], index: usize) -> u8 {
    // SAFETY: the caller guarantees index < bytes.len(); the assertion in the
    // safe wrapper enforces that contract before this call.
    *bytes.get_unchecked(index)
}
```

### RULE rust/concurrency/no-lock-across-await (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a `Mutex` or `RwLock` guard from an `Arc<Mutex<_>>` / `Arc<RwLock<_>>` is held across an `.await`, blocking I/O, or a re-entrant lock of the same mutex.
**Enforcement**: judgment — the agent traces the guard's lifetime from `lock()` / `read()` / `write()` to drop and flags any span covering an `.await`, blocking call, or same-mutex re-lock.
**Trigger**: **/*.rs
**Why**: holding a lock across an await or blocking work blocks the runtime and invites deadlock; cloning the guarded value out first keeps the critical section small.

#### Bad

```rust
async fn save(&self, order: Order) -> Result<(), StoreError> {
    let mut state = self.state.lock().unwrap();
    let body = serde_json::to_vec(&order)?;
    write_all(&self.path, &body).await?; // guard held across await
    state.orders.insert(order.id, order);
    Ok(())
}
```

#### Good

```rust
async fn save(&self, order: Order) -> Result<(), StoreError> {
    let body = serde_json::to_vec(&order)?;
    write_all(&self.path, &body).await?;
    let mut state = self.state.lock().unwrap();
    state.orders.insert(order.id, order);
    Ok(())
}
```

### RULE rust/ui/no-blocking-io-in-frame (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a UI frame handler (for example `eframe::App::update`) performs blocking I/O, `std::thread::sleep`, or long CPU work on the UI thread.
**Enforcement**: `rules/rust/no-blocking-io-in-frame.yml` (mechanical first-pass flags `std::thread::sleep`, `std::fs::read`, and `std::fs::read_to_string` inside `eframe::App::{ui,update,logic}` unless inside a `std::thread::spawn` closure) + judgment-tier LLM adjudication for each finding — the agent confirms the call runs on the UI thread rather than inside a worker thread or task; background work belongs on a worker thread or task whose result the frame polls.
**Trigger**: **/*.rs
**Why**: the frame loop runs on the UI thread every repaint, so blocking work there freezes the window; moving the work off the thread keeps the UI responsive.

#### Bad

```rust
impl eframe::App for OrderApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        self.orders = std::fs::read_to_string("orders.json").unwrap();
        ctx.request_repaint();
    }
}
```

#### Good

```rust
impl eframe::App for OrderApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        if self.orders.is_none() && self.loader.is_none() {
            let (tx, rx) = std::sync::mpsc::channel();
            std::thread::spawn(move || {
                let _ = tx.send(std::fs::read_to_string("orders.json"));
            });
            self.loader = Some(rx);
        }
        if let Some(rx) = &self.loader {
            if let Ok(body) = rx.try_recv() {
                self.orders = Some(body);
                self.loader = None;
            }
        }
        ctx.request_repaint();
    }
}
```

### RULE rust/lint/no-blanket-allow (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a crate-level or item-level attribute is `allow(warnings)` or `allow(clippy::all)` (including variants with additional lints, e.g. `#[allow(warnings, dead_code)]`).
**Enforcement**: `rules/rust/no-blanket-allow.yml` (mechanical first-pass flags `attribute_item` / `inner_attribute_item` nodes whose `allow(...)` argument list contains `warnings` or `clippy::all` as a lint name).
**Trigger**: **/*.rs
**Why**: `allow(warnings)` and `allow(clippy::all)` silence every lint for the item or crate, hiding real defects; allow only the specific lint you need and explain why in a comment.

#### Bad

```rust
#[allow(warnings)]
fn helper() {}

#[allow(clippy::all)]
fn other() {}
```

#### Good

```rust
#[allow(dead_code)]
fn helper() {}

#[expect(unused_variables)]
fn other(x: i32) {}
```

### RULE rust/persistence/atomic-replace-save (MUST)

**Owner**: rust-quality-assistant
**Applies when**: a save path overwrites an existing user data file with `std::fs::write` or `File::create` in place instead of writing a sibling temp file and renaming it into place.
**Enforcement**: `rules/rust/atomic-replace-save.yml` (mechanical first-pass flags `std::fs::write` / `std::fs::File::create` in save-caller files — scoped via `files:` to save-caller file names — not followed by a `std::fs::rename` / `.persist(...)` in the same or the next statement) + judgment-tier LLM adjudication for each finding — the agent confirms the write targets user data rather than a temp file or cache.
**Trigger**: **/*.rs
**Why**: a crash or power loss mid-write truncates the user's only copy; writing a sibling temp file and renaming it into place makes the replace atomic on the same filesystem.

#### Bad

```rust
fn save_document(path: &Path, doc: &Document) -> Result<(), SaveError> {
    let bytes = serde_json::to_vec(doc)?;
    std::fs::write(path, bytes)?;
    Ok(())
}
```

#### Good

```rust
fn save_document(path: &Path, doc: &Document) -> Result<(), SaveError> {
    let bytes = serde_json::to_vec(doc)?;
    let tmp = path.with_extension("json.tmp");
    std::fs::write(&tmp, &bytes)?;
    std::fs::rename(&tmp, path)?;
    Ok(())
}
```

### RULE rust/state/recheck-state-on-background-result (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a background worker, task, or thread completes and its result is applied to the UI or model without re-checking the user's current state — the active selection, open item, or current mode — including a completion or fallback handler that reopens or restores an item the user closed or replaced while the work ran, or an operation enabled before background work completes that reads state the background work has not yet populated.
**Enforcement**: judgment — the agent traces where a background result is received, including the fallback branch taken when the work finishes, and flags an unconditional apply when the user could have changed the relevant state while the work ran; the apply must re-check the current state and discard or redirect a result that no longer matches.
**Trigger**: **/*.rs
**Why**: background work runs while the user keeps interacting; applying a completed result without re-checking what the user is doing now overwrites a newer selection, discards unsaved edits, or moves focus the user already left.

#### Bad

```rust
fn on_profile_loaded(&mut self, profile: Profile) {
    self.profile = profile;
    self.editor_name = self.profile.name.clone(); // overwrites what the user typed
}
```

#### Good

```rust
fn on_profile_loaded(&mut self, profile: Profile) {
    self.profile = profile;
    if !self.editor_dirty {
        self.editor_name = self.profile.name.clone();
    }
}
```

### RULE rust/state/restore-full-state-on-cancel (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a cancelled or failed operation restores part of the earlier state — for example an order form restores its items but not its discount or currency, or a boolean mode flag captured before the operation is not restored on the error or cancel branch — or a cancelled worker publishes a partial result.
**Enforcement**: judgment — the agent compares every field saved before an operation (including a mode or flag captured by the caller) with what cancel or failure restores, and checks that no cancelled worker sends a partial result to the receiver.
**Trigger**: **/*.rs
**Why**: a partial restore leaves the model in a state the user never asked for (the old items with the new discount), and a partial result from a cancelled worker is applied as if the work had completed.

#### Bad

```rust
fn cancel_checkout(&mut self) {
    self.items = self.previous_items.clone(); // discount and currency are lost
}
```

#### Good

```rust
fn cancel_checkout(&mut self) {
    self.items = self.previous_items.clone();
    self.discount = self.previous_discount;
    self.currency = self.previous_currency;
}
```

### RULE rust/input/checked-arithmetic (MUST)

**Owner**: rust-quality-assistant
**Applies when**: index, size, or quantity arithmetic on untrusted input (user input, file, network) uses unchecked operators (`+`, `-`, `*`) that can overflow, underflow, or panic.
**Enforcement**: judgment — the agent checks whether the operands can come from untrusted input and whether the arithmetic uses checked, saturating, or overflow-checked forms with an error path.
**Trigger**: **/*.rs
**Why**: an unchecked add, subtract, or multiply on a value the user supplies panics in debug builds and wraps in release builds, silently producing a wrong total, index, or quantity.

#### Bad

```rust
let total = order.quantity * order.unit_price;
let remaining = order.total - order.paid;
```

#### Good

```rust
let total = order
    .quantity
    .checked_mul(order.unit_price)
    .ok_or(OrderError::Overflow)?;
let remaining = order
    .total
    .checked_sub(order.paid)
    .ok_or(OrderError::Overflow)?;
```

### RULE rust/input/limit-parse-size-and-nesting (MUST)

**Owner**: rust-quality-assistant
**Applies when**: untrusted input (user input, file, network) is parsed without a limit on its size, token count, or nesting depth.
**Enforcement**: judgment — the agent checks that the parser caps input length, token count, and recursion or nesting depth, and returns an error rather than recursing or allocating without bound.
**Trigger**: **/*.rs
**Why**: unbounded size, token count, or nesting turns a malformed or hostile input into stack overflow, memory exhaustion, or an unresponsive process.

#### Bad

```rust
fn parse_filter(input: &str) -> Result<Filter, FilterError> {
    let tokens = tokenize(input);
    parse_group(&tokens, 0) // no length cap, no depth cap
}
```

#### Good

```rust
const MAX_FILTER_BYTES: usize = 16 * 1024;
const MAX_DEPTH: usize = 32;

fn parse_filter(input: &str) -> Result<Filter, FilterError> {
    if input.len() > MAX_FILTER_BYTES {
        return Err(FilterError::TooLarge);
    }
    let tokens = tokenize(input)?;
    parse_group(&tokens, 0, MAX_DEPTH)
}
```

### RULE rust/ordering/total-order-comparator (SHOULD)

**Owner**: rust-quality-assistant
**Applies when**: a sort comparator (or `Ord` / `PartialOrd` implementation) can return inconsistent results across mixed types or values — for example a comparator that depends on which value comes first, so the ordering is not a total order.
**Enforcement**: judgment — the agent checks that the comparator is antisymmetric, transitive, and consistent for every pair of inputs, including mixed types and equal values; a comparator that depends on the input order is not a total order.
**Trigger**: **/*.rs
**Why**: a comparator that is not a consistent total order makes sort results depend on the input order and can violate the invariants `sort` relies on.

#### Bad

```rust
fn compare(a: &OrderKey, b: &OrderKey) -> Ordering {
    match (a, b) {
        (OrderKey::Number(x), OrderKey::Number(y)) => x.partial_cmp(y).unwrap_or(Ordering::Equal),
        (OrderKey::Label(x), OrderKey::Label(y)) => x.cmp(y),
        // cross-type compares as text: Number(9) == Label("9"), Number(9) < Number(10),
        // but Number(10) < Label("9") — not transitive
        (OrderKey::Number(x), OrderKey::Label(t)) => x.to_string().cmp(t),
        (OrderKey::Label(t), OrderKey::Number(x)) => t.cmp(&x.to_string()),
    }
}
```

#### Good

```rust
fn compare(a: &OrderKey, b: &OrderKey) -> Ordering {
    a.rank().cmp(&b.rank()).then_with(|| match (a, b) {
        (OrderKey::Number(x), OrderKey::Number(y)) => x.total_cmp(y),
        (OrderKey::Label(x), OrderKey::Label(y)) => x.cmp(y),
        _ => Ordering::Equal,
    })
}
```

### RULE rust/path/confine-resolved-path-to-root (MUST)

**Owner**: rust-quality-assistant
**Applies when**: a path derived from untrusted input (link target, URI, path parameter) is resolved — including `..`, absolute paths, and symlinks — and used without checking that it stays inside the intended root.
**Enforcement**: judgment — the agent checks that a user-supplied path is resolved (canonicalized where possible) and then verified to stay inside the root, failing closed when it cannot be resolved.
**Trigger**: **/*.rs
**Why**: a path that is joined and used without a confinement check lets `..`, an absolute path, or a symlink escape the root and read or write a file outside it; a path that cannot be resolved must be rejected, not accepted.

#### Bad

```rust
fn resolve(root: &Path, target: &str) -> PathBuf {
    root.join(target) // `../secret` escapes the root
}
```

#### Good

```rust
fn resolve(root: &Path, target: &str) -> Result<PathBuf, PathError> {
    let root = root.canonicalize().map_err(|_| PathError::Unresolvable)?;
    let path = root
        .join(target)
        .canonicalize()
        .map_err(|_| PathError::Unresolvable)?;
    if !path.starts_with(&root) {
        return Err(PathError::EscapesRoot);
    }
    Ok(path)
}
```

## Antipatterns

- **Swallowing a panic path with `unwrap()`** — reaching for `unwrap()` on I/O, parsing, or user input turns a recoverable error into a crash; use `?` with context.
- **Cloning to satisfy a read-only parameter** — clone only when ownership must transfer; otherwise borrow or slice.
- **Rebuilding a path from `to_string_lossy()`** — the lossy conversion mangles non-UTF-8 bytes; keep the original `Path`/`PathBuf` and borrow it.
- **Discarding `ExitStatus`** — `.status()?;` treats a non-zero exit as success; check `.success()` and return an error.
- **Blanket `allow(warnings)` / `allow(clippy::all)`** — silences every lint in the item or crate; allow only the specific lint with a comment.
- **Unsafe without a stated invariant** — an `unsafe` block or `unsafe impl Send`/`Sync` with no `// SAFETY:` comment is an unproven claim.
- **Holding a lock across `.await`** — narrow the critical section so no guard survives an await point or blocking call.
- **Blocking work on the UI thread** — file reads, network calls, and sleeps belong off the frame handler.
- **In-place file overwrite** — write a sibling temp file and rename; a direct overwrite can leave the file truncated after a crash.
- **Applying a background result without re-checking state** — re-check the user's current selection or mode before applying a completed background result.
- **Partial state restore on cancel or failure** — restore every field saved before the operation, not part of them, and never publish a partial result from a cancelled worker.
- **Unchecked arithmetic on untrusted input** — use checked, saturating, or overflow-checked arithmetic with an error path.
- **Unbounded parsing** — cap input size, token count, and nesting depth when parsing untrusted input.
- **Non-total-order comparator** — a comparator must be antisymmetric, transitive, and consistent for every pair, including mixed types.
- **Unconfined resolved path** — resolve a path and verify it stays inside its root; fail closed when it cannot be resolved.

## Related

- [Rule Block Schema](rule-block-schema.md) — `### RULE` block contract and index schema
- [Maintainability Review Guide](maintainability-review-guide.md) — language-agnostic maintainability smells on changed files
- [Code Smell Vocabulary](code-smell-vocabulary.md) — shared structural vocabulary
