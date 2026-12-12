//! Compiles the bundled syntaxes of the groups turned on (this crate's features) into one linked set, as bytes the
//! crate embeds, so an app never reads YAML.

#[path = "src/groups.rs"]
mod groups;
#[path = "src/read.rs"]
mod read;

use fabric_highlight::SyntaxSet;
use std::path::PathBuf;

fn main() {
    let root = PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").expect("Cargo names the crate's folder"));
    let folder = root.join("syntaxes");
    for watched in ["syntaxes", "src/groups.rs", "src/read.rs"] {
        println!("cargo:rerun-if-changed={watched}");
    }
    let on: Vec<&str> = groups::GROUPS.iter().map(|(group, _)| *group).filter(|group| std::env::var(format!("CARGO_FEATURE_{}", group.to_uppercase())).is_ok()).collect();
    let mut defs = Vec::new();
    for path in read::syntax_files(&folder) {
        let name = read::file_name(&path);
        let group = groups::group_of(name).unwrap_or_else(|| panic!("{} is in no group: add it to src/groups.rs", path.display()));
        if on.contains(&group) {
            defs.push(read::read_file(&path).unwrap_or_else(|e| panic!("{e}")));
        }
    }
    let (set, _) = SyntaxSet::link(defs);
    let out = PathBuf::from(std::env::var("OUT_DIR").expect("Cargo names a folder for what's built")).join("syntaxes.bin");
    std::fs::write(&out, set.to_bytes()).unwrap_or_else(|e| panic!("{}: {e}", out.display()));
}
