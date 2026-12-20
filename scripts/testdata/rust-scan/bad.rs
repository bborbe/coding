// Positive fixture for the rust/* mechanical rules (the save-caller-scoped
// rule is exercised by vault.rs). Every rule listed below must report a finding.
use std::path::{Path, PathBuf};
use std::process::Command;

// rust/lint/no-blanket-allow
#[allow(warnings)]
fn helper() {}

// rust/path/preserve-native-path
fn rebuild_path(p: &Path) -> PathBuf {
    PathBuf::from(p.to_string_lossy().into_owned())
}

// rust/process/check-exit-status
fn run_git() -> Result<(), Box<dyn std::error::Error>> {
    Command::new("git").status()?;
    Ok(())
}

// rust/ui/no-blocking-io-in-frame
struct OrderApp {
    orders: Option<String>,
}

impl eframe::App for OrderApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        self.orders = std::fs::read_to_string("orders.json").ok();
        ctx.request_repaint();
    }
}
