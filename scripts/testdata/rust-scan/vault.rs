// Positive fixture for the save-caller-scoped rust/persistence/atomic-replace-save
// rule (it applies to files matching the save-caller `files:` globs).
use std::path::Path;

fn save_document(path: &Path, doc: &Document) -> Result<(), SaveError> {
    let bytes = serde_json::to_vec(doc)?;
    std::fs::write(path, bytes)?;
    Ok(())
}
