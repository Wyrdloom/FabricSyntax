//! The syntaxes Fabric Highlighter bundles: bat's (see `syntaxes/NOTICES.md` for each one's source and licence) and
//! Fabric Syntax's own, linked and compiled when this crate's built ([`all`]), in groups an app turns on as features
//! (`web`, `systems`, `scripting`, `data`, `markup`; `all`, the default, is every one).

mod groups;
mod read;

pub use groups::{GROUPS, group_of};
use fabric_highlight::{SyntaxDefinition, SyntaxSet};
use std::path::{Path, PathBuf};
use std::sync::LazyLock;

static ALL: LazyLock<SyntaxSet> = LazyLock::new(|| SyntaxSet::from_bytes(include_bytes!(concat!(env!("OUT_DIR"), "/syntaxes.bin"))).expect("the syntaxes build.rs compiled read back"));

/// The syntaxes of the groups turned on, compiled when the crate was built (Plain Text among them, always).
pub fn all() -> &'static SyntaxSet {
    &ALL
}

/// The folder the bundled syntaxes' sources are kept in, for this crate's own tests and examples: found when they
/// run (Cargo names the crate's folder then), so a checkout that moved is still read where it is now; else where the
/// crate was built.
pub fn sources() -> PathBuf {
    let built = Path::new(env!("CARGO_MANIFEST_DIR"));
    let running = std::env::var_os("CARGO_MANIFEST_DIR").map(PathBuf::from);
    running.filter(|dir| dir.join("syntaxes/NOTICES.md").is_file()).unwrap_or_else(|| built.to_path_buf()).join("syntaxes")
}

/// Every `.sublime-syntax` file under `folder`, read: each definition, or why its file couldn't be read.
pub fn read_folder(folder: &Path) -> Vec<Result<SyntaxDefinition, String>> {
    read::syntax_files(folder).iter().map(|path| read::read_file(path)).collect()
}

/// Every bundled syntax read from its source and linked (as [`all`] is with every group on), and what couldn't be
/// read or found: for checking the sources, not for apps.
pub fn link_sources() -> (SyntaxSet, Vec<String>) {
    let mut problems = Vec::new();
    let defs = read_folder(&sources()).into_iter().filter_map(|d| d.map_err(|e| problems.push(e)).ok()).collect();
    let (set, warnings) = SyntaxSet::link(defs);
    problems.extend(warnings);
    (set, problems)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_bundled_syntax_is_in_a_group() {
        let files = read::syntax_files(&sources());
        assert!(files.len() > 200, "only {} syntaxes found", files.len());
        let missing: Vec<String> = files.iter().map(|p| read::file_name(p).to_string()).filter(|name| group_of(name).is_none()).collect();
        assert!(missing.is_empty(), "in no group of src/groups.rs: {missing:?}");
    }

    /// With every group on, the compiled set is the set the sources link into.
    #[cfg(all(feature = "web", feature = "systems", feature = "scripting", feature = "data", feature = "markup"))]
    #[test]
    fn the_compiled_syntaxes_are_the_sources_linked() {
        assert_eq!(all().to_bytes(), link_sources().0.to_bytes());
        assert!(all().find_by_extension("rs").is_some());
        assert!(all().find_by_extension("ps1").is_some());
    }
}
