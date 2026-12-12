//! Reading the bundled syntaxes' sources: by build.rs, to compile them, and by the crate's tests.

use fabric_highlight::SyntaxDefinition;
use std::path::{Path, PathBuf};

/// Every `.sublime-syntax` file under `folder`, in order.
pub fn syntax_files(folder: &Path) -> Vec<PathBuf> {
    let mut files = Vec::new();
    collect(folder, &mut files);
    files.sort();
    files
}

/// A syntax file's name without its extension, which other syntaxes name it by.
pub fn file_name(path: &Path) -> &str {
    path.file_stem().and_then(|s| s.to_str()).unwrap_or_default()
}

/// The syntax file at `path`, read, or why it couldn't be.
pub fn read_file(path: &Path) -> Result<SyntaxDefinition, String> {
    let text = std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
    SyntaxDefinition::from_yaml(&text, file_name(path)).map_err(|e| format!("{}: {e}", path.display()))
}

fn collect(folder: &Path, out: &mut Vec<PathBuf>) {
    let Ok(entries) = std::fs::read_dir(folder) else { return };
    for entry in entries.flatten() {
        let path = entry.path();
        if path.is_dir() {
            collect(&path, out);
        } else if path.extension().is_some_and(|e| e == "sublime-syntax") {
            out.push(path);
        }
    }
}
