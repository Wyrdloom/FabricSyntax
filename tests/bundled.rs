//! Every bundled syntax is read and linked, with every regex in it read, and passes its own syntax tests.

use std::path::Path;

/// Contexts and syntaxes the bundled syntaxes name that none of them has (Sublime Text leaves them out too).
#[test]
fn every_bundled_syntax_is_read_linked_and_its_regexes_compiled() {
    let (set, problems) = fabric_syntaxes::link_sources();
    let errors = set.regex_errors();
    assert!(set.syntaxes().len() > 200, "{} syntaxes", set.syntaxes().len());
    let unread: Vec<&String> = problems.iter().filter(|p| !p.contains(": no context ")).collect();
    assert!(unread.is_empty() && errors.is_empty(), "{} not read:\n{:?}\n\n{} regexes not read:\n{}", unread.len(), unread, errors.len(), errors.join("\n"));
}

fn tests_in(folder: &Path, out: &mut Vec<std::path::PathBuf>) {
    for entry in std::fs::read_dir(folder).into_iter().flatten().flatten() {
        let path = entry.path();
        if path.is_dir() {
            tests_in(&path, out);
        } else if path.file_name().and_then(|n| n.to_str()).is_some_and(|n| n.starts_with("syntax_test_")) {
            out.push(path);
        }
    }
}

#[test]
fn every_bundled_syntax_test_passes() {
    let (set, _) = fabric_syntaxes::link_sources();
    let mut files = Vec::new();
    let sources = fabric_syntaxes::sources();
    tests_in(&sources, &mut files);
    files.sort();
    // (None found is no pass: the folder read is the wrong one)
    assert!(files.len() > 150, "only {} syntax tests found in {}", files.len(), sources.display());
    let mut report = Vec::new();
    let (mut passed, mut failed) = (0, 0);
    for file in &files {
        let Ok(text) = std::fs::read_to_string(file) else { continue };
        let name = file.strip_prefix(&sources).unwrap_or(file).display().to_string();
        match fabric_highlight::syntax_test::run(&set, &text) {
            Err(e) => report.push(format!("{name}: {e}")),
            Ok(outcome) if outcome.failures.is_empty() => passed += 1,
            Ok(outcome) => {
                failed += 1;
                report.push(format!("{name}: {} of {} assertions failed, first: {}", outcome.failures.len(), outcome.assertions, outcome.failures[0]));
            }
        }
    }
    assert!(report.is_empty(), "{passed} passed, {failed} failed:\n{}", report.join("\n"));
}
