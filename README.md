# Fabric Syntax

Fabric Syntax bundles the syntaxes Fabric Highlighter runs: bat's (each with its licence, listed in `syntaxes/NOTICES.md`) and our own PowerShell, Proxy Terminal and Razor syntaxes (`syntaxes/03_Ours`), compiled when the crate is built (`build.rs`, with `fabric_highlight`), so an app never reads YAML: `fabric_syntax::all()` is the linked set. Features pick the groups carried, each syntax in one (`src/groups.rs`): `web`, `systems`, `scripting`, `data`, `markup`; `all`, the default, is every one.

Fabric Syntax's docs live in [Task Proxy](https://www.taskproxy.com), as pages in this repository's `.taskproxy/` folder:
[Fabric Syntax](.taskproxy/pages/551b7713-d237-4eb4-9666-9f777abb44da.md) and
[Publish](.taskproxy/pages/78c6b39c-073f-4bba-87c3-023c20dc5a90.md) (it goes to crates.io; `PowerShell/Publish.ps1` runs before each commit).

Licensed under the MIT license or the Apache License 2.0, at your option. The bundled syntaxes are each under their own licence, listed in `syntaxes/NOTICES.md`.
