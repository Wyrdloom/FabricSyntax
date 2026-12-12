//! Runs one syntax test file and prints its failures: `cargo run --release --example syntax_test -- FILE [MOST]`.

fn main() {
    let mut args = std::env::args().skip(1);
    let file = args.next().expect("a syntax test file");
    let most: usize = args.next().and_then(|n| n.parse().ok()).unwrap_or(20);
    let (set, _) = fabric_syntaxes::link_sources();
    let text = std::fs::read_to_string(&file).expect("the file read");
    match fabric_highlight::syntax_test::run(&set, &text) {
        Err(e) => println!("{e}"),
        Ok(outcome) => {
            println!("{}: {} of {} assertions failed", outcome.syntax, outcome.failures.len(), outcome.assertions);
            for failure in outcome.failures.iter().take(most) {
                println!("  {failure}");
            }
        }
    }
}
