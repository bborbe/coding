// Negative fixture for the save-caller-scoped rust/persistence/atomic-replace-save
// rule: the atomic temp-file-then-rename save must report zero findings.
use std::path::Path;

fn save_document(path: &Path, doc: &Document) -> Result<(), SaveError> {
    let bytes = serde_json::to_vec(doc)?;
    let tmp = path.with_extension("json.tmp");
    std::fs::write(&tmp, &bytes)?;
    std::fs::rename(&tmp, path)?;
    Ok(())
}
