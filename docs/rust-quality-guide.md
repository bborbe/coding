# Rust Quality Guide

Review rules for Rust code: error and panic handling, ownership and API design, unsafe and FFI soundness, concurrency and UI threading, and module and persistence patterns. Mechanical rules are enforced by ast-grep YAML under `rules/rust/`; the remaining rules are judgment-tier. Formatting and lint stay with Cargo tooling (`cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`); this guide adds the review depth those tools do not cover.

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
**Applies when**: a function clones a `String`, `Vec`, or other owned value only to pass it to a callee that reads it, or takes `&String` / `&Vec<T>` / `&PathBuf` where `&str` / `&[T]` / `&Path` would do.
**Enforcement**: judgment — the agent checks whether the clone is needed for ownership transfer or whether a borrow or slice satisfies the callee, and whether the parameter type is the borrow form.
**Trigger**: **/*.rs
**Why**: cloning at the boundary copies data that is only read, and `&String` / `&Vec<T>` force every caller into an owned allocation; borrowing or slicing makes the call site cheaper and states the ownership intent.

#### Bad

```rust
fn total_price(items: &Vec<OrderItem>) -> u64 {
    items.iter().map(|item| item.price).sum()
}

fn format_label(name: &String) -> String {
    format!("Order: {}", name.clone())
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

## Related

- [Rule Block Schema](rule-block-schema.md) — `### RULE` block contract and index schema
- [Maintainability Review Guide](maintainability-review-guide.md) — language-agnostic maintainability smells on changed files
- [Code Smell Vocabulary](code-smell-vocabulary.md) — shared structural vocabulary
