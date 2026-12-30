// The group (a feature of this crate) each bundled syntax is in, by its file's name: read by build.rs, which compiles
// only the groups turned on, and by the crate, whose test checks every syntax is in one. A syntax one group embeds
// from another (a Markdown fence's language) is plain unless that group is on too.

/// Each group and the syntaxes in it.
pub const GROUPS: &[(&str, &[&str])] = &[
    (
        "web",
        &[
            "ASP", "HTML-ASP", "CSS", "HTML", "JavaScript", "Regular Expressions (JavaScript)", "PHP Source", "PHP", "Regular Expressions (PHP)",
            "HTML (Rails)", "JavaScript (Rails)", "Ruby Haml", "Java Server Pages (JSP)", "HTML (Erlang)", "HTML (Tcl)", "cfml", "cfscript-in-tags",
            "cfscript", "testbox", "CoffeeScript", "HTML (EEx)", "Elm Compile Messages", "Elm Documentation", "Elm", "GraphQL", "HTML (Twig)",
            "http-request-response", "JavaScript (Babel)", "HTML (Jinja2)", "Jinja Templates", "LESS", "LiveScript", "Sass", "SCSS", "Slim", "Stylus",
            "Razor", "Svelte", "TypeScript", "TypsecriptReact", "Vue Component", "purescript", "QML",
        ],
    ),
    (
        "systems",
        &[
            "ActionScript", "Build", "C#", "C++", "C", "DMD Output", "D", "Erlang", "Go", "Gomod", "Gosum", "Groovy", "Haskell", "Literate Haskell",
            "JavaDoc", "Java", "Objective-C++", "Objective-C", "camlp4", "OCamllex", "OCaml", "OCamlyacc", "Pascal", "Cargo", "Rust", "Scala",
            "Clojure", "Lisp", "Ada", "Assembly (ARM)", "Assembly (x86_64)", "ACUCOBOL", "COBOL", "dir", "jcl", "OpenCOBOL", "utreport", "Crystal",
            "Dart", "Elixir", "Regular Expressions (Elixir)", "FortranFixedForm", "FortranModern", "FortranNamelist", "GFortranBuild", "OpenMP", "F#",
            "GLSL", "idris2", "Kotlin", "Lean", "LLVM", "Nim", "Racket", "SML", "navbar", "VHDL", "Solidity", "Vyper", "Odin", "Swift",
            "SystemVerilog", "Verilog", "wgsl", "Zig",
        ],
    ),
    (
        "scripting",
        &[
            "AppleScript", "Batch File", "Lua", "Makefile", "Make Output", "Matlab", "Perl", "Python", "Regular Expressions (Python)", "Ruby on Rails",
            "RegExp", "R Console", "Rd (R Documentation)", "R", "Ruby", "Bash", "commands-builtin-shell-bash", "Shell-Unix-Generic", "Tcl", "AWK",
            "CMake C Header", "CMake C++ Header", "CMakeCommands", "CMake", "cmd-help", "Dockerfile-bash", "Dockerfile", "fish", "GDScript", "gnuplot",
            "Julia", "Ninja", "NSIS", "Puppet", "Robot", "SLS", "JQ", "VimL", "PowerShell", "ProxyTerminal",
        ],
    ),
    (
        "data",
        &[
            "Diff", "Git Attributes", "Git Commit", "Git Common", "Git Config", "Git Ignore", "Git Link", "Git Log", "Git Mailmap", "Git Rebase", "DOT",
            "JavaProperties", "JSON", "SQL (Rails)", "SQL", "XML", "YAML", "Apache", "apt-source-list", "Cabal", "Caddyfile", "CMakeCache", "CpuInfo",
            "Crontab", "CSV-comma", "CSV-pipe", "CSV-semi-colon", "CSV", "TSV", "CUE", "DotENV", "email", "Fstab", "Group", "hosts", "INI", "jsonnet",
            "log", "MemInfo", "nginx", "Nix", "Passwd", "Protobuf", "ProtobufText", "Rego", "Requirementstxt", "Resolv", "show-nonprintable",
            "Authorized Keys", "Known Hosts", "Private Key", "SSH Common", "SSH Config", "SSH Crypto", "SSHD Config", "strace", "syslog",
            "JSON (Terraform)", "Terraform", "TOML", "varlink",
        ],
    ),
    (
        "markup",
        &[
            "Bibtex", "LaTeX Log", "LaTeX", "TeX", "Markdown", "MultiMarkdown", "reStructuredText", "Textile", "AsciiDoc", "Man Page", "Manpage",
            "MediawikerPanel", "MediawikiNG", "Org mode", "TodoTxt", "Build Results", "TypstCode", "Typst", "VimHelp",
        ],
    ),
];

/// The group a syntax file (by its name without `.sublime-syntax`) is in.
pub fn group_of(file_name: &str) -> Option<&'static str> {
    GROUPS.iter().find(|(_, names)| names.contains(&file_name)).map(|(group, _)| *group)
}
