//! Prints the scope ops of each line of a file highlighted with a syntax (by name or scope), one line each, once the
//! whole file's highlighted (a `fail` can redo lines before it): `cargo run --release --example dump -- SYNTAX FILE`.

use fabric_highlight::{ParseState, ScopeStackOp};

fn main() {
    let mut args = std::env::args().skip(1);
    let syntax = args.next().expect("a syntax");
    let file = args.next().expect("a file");
    let (set, _) = fabric_syntaxes::link_sources();
    let info = set.find_by_name(&syntax).or_else(|| set.find_by_scope(&syntax)).expect("the syntax");
    let mut state = ParseState::new(info);
    let text = std::fs::read_to_string(&file).expect("the file");
    let mut lines: Vec<Vec<(usize, ScopeStackOp)>> = Vec::new();
    for line in text.split_inclusive('\n') {
        let line = line.trim_end_matches('\n').trim_end_matches('\r');
        let parsed = state.parse_line(&format!("{line}\n"), &set);
        lines.truncate(lines.len() - parsed.redone.len());
        lines.extend(parsed.redone);
        lines.push(parsed.ops);
    }
    for (n, ops) in lines.into_iter().enumerate() {
        let shown: Vec<String> = ops
            .into_iter()
            .map(|(p, op)| match op {
                ScopeStackOp::Push(s) => format!("{p}+{}", set.scopes().name(s)),
                ScopeStackOp::Pop(k) => format!("{p}-{k}"),
                ScopeStackOp::Clear(c) => format!("{p}c{c:?}"),
                ScopeStackOp::Restore => format!("{p}r"),
                ScopeStackOp::Noop => format!("{p}n"),
            })
            .collect();
        println!("{} {}", n + 1, shown.join(" "));
    }
}
