// Negative fixture for the rust/* mechanical rules: must report zero findings.
use std::path::{Path, PathBuf};
use std::process::Command;

#[allow(dead_code)]
fn helper() {}

fn keep_native_path(p: &Path) -> PathBuf {
    p.to_path_buf()
}

fn run_git() -> Result<(), Box<dyn std::error::Error>> {
    let status = Command::new("git").status()?;
    if !status.success() {
        return Err("git failed".into());
    }
    Ok(())
}

struct OrderApp {
    orders: Option<String>,
    loader: Option<std::sync::mpsc::Receiver<std::io::Result<String>>>,
}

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
            if let Ok(Ok(body)) = rx.try_recv() {
                self.orders = Some(body);
                self.loader = None;
            }
        }
        ctx.request_repaint();
    }
}
