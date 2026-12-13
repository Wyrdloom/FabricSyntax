<#
.SYNOPSIS
Gets the syntaxes Fabric Syntax bundles: bat's, at a pinned release, with the patches bat applies to them.

.DESCRIPTION
Clones bat (https://github.com/sharkdp/bat) at -Tag, with its syntax submodules, into a temporary folder, applies bat's
patches to its syntaxes as bat's own build does (but those that only work around syntect, which Fabric Highlighter runs
as their authors wrote them), and copies into syntaxes:
- every .sublime-syntax file, in the folders bat keeps them in (01_Packages, 02_Extra);
- each bundled syntax's tests (syntax_test_*), beside it: those whose header names a .sublime-syntax file copied
  (tests of a .tmLanguage grammar, or of a syntax left out, are left out with it);
- each package's licence (LICENSE*, COPYING*), beside its syntaxes.

Fabric Syntax's own patches, in patches, are applied after bat's, before copying: Python's first line knowing
`uv`, and the Julia test's two assertions written for a newer RegExp syntax than the one bundled taken out.

Bat's PowerShell syntax is left out: Fabric Syntax's own, in 03_Ours, takes its place. So are the tests that don't
describe the syntax bundled beside them, each named in $leftOut with why. Everything else in
syntaxes/01_Packages and 02_Extra is replaced; 03_Ours is never touched. NOTICES.md lists each package
copied and its licence.

.PARAMETER Tag
The bat release whose syntaxes are copied.

.PARAMETER Source
The bat repository cloned: bat's on GitHub, unless another (a copy of it) is named.
#>
[CmdletBinding()]
param(
    [string]$Tag = 'v0.27.0',
    [string]$Source = 'https://github.com/sharkdp/bat.git'
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$destination = Join-Path $root 'syntaxes'
$temporary = Join-Path ([System.IO.Path]::GetTempPath()) "fabric-syntaxes-$([guid]::NewGuid().ToString('N'))"

# Bat's files left out, and why: its PowerShell syntax, which this crate has its own of, and tests that don't describe
# the syntax bundled beside them (they expect scopes it never gives, so no engine could pass them)
$leftOut = @(
    '02_Extra/PowerShell.sublime-syntax'
    '02_Extra/Elixir/syntax_test_elixir.ex'                          # expects variable.other where the syntax gives none
    '02_Extra/Gomod/syntax_test_gomod.mod'                           # expects comment.gomod; the syntax gives comment.line.gomod
    '02_Extra/Gomod/syntax_test_gosum.sum'                           # expects punctuation.separator.gosum; the syntax gives constant.language.gosum
    '02_Extra/GraphQL/tests/syntax_test_graphql.gql'                 # expects comment.block.documentation; the syntax gives a string
    '02_Extra/MediaWiki/syntax_test_MediawikiNG.mediawiki'           # expects an older Python syntax's scope for `from`
    '02_Extra/SystemVerilog/syntax_test_SystemVerilog.sv'            # expects scopes for ports and externs the syntax doesn't give
    '02_Extra/http-request-response/syntax_test_http.http'           # expects CSS's tags scoped as HTML's
    '02_Extra/syntax_test_csv.csv'                                   # expects fields in fours; the syntax has five
    '02_Extra/syntax_test_tsv.tsv'                                   # expects fields in fours; the syntax has five
)

# Bat's patches not applied, and why: each takes out or replaces rules syntect can't run, which Fabric Highlighter runs,
# so the syntax's own tests pass with it as written. (Python's patch also adds `uv` to the first line it knows, which
# patches puts back.)
$skippedPatches = @(
    'Lisp.sublime-syntax.patch',     # replaces Lisp with a newer syntax its tests don't describe
    'Markdown.sublime-syntax.patch', # takes out the setext headings' branch points
    'Python.sublime-syntax.patch'    # takes out the dictionary and set lookaheads
)

try {
    Write-Host "Cloning bat $Tag with its syntaxes..."
    & git clone --quiet --depth 1 --branch $Tag --recurse-submodules --shallow-submodules $Source $temporary
    if ($LASTEXITCODE -ne 0) { throw "git clone of bat $Tag failed ($LASTEXITCODE)" }

    $assets = Join-Path $temporary 'assets'
    Write-Host 'Applying bat''s patches...'
    foreach ($patch in Get-ChildItem -LiteralPath (Join-Path $assets 'patches') -Filter '*.sublime-syntax.patch' | Sort-Object Name) {
        if ($skippedPatches -contains $patch.Name) { continue }
        & patch --quiet --strip=0 "--directory=$assets" "--input=$($patch.FullName)"
        if ($LASTEXITCODE -ne 0) { throw "bat's patch $($patch.Name) didn't apply ($LASTEXITCODE)" }
    }

    $source = Join-Path $assets 'syntaxes'
    Write-Host 'Applying Fabric Syntax''s own patches...'
    foreach ($patch in Get-ChildItem -LiteralPath (Join-Path $root 'patches') -Filter '*.patch' | Sort-Object Name) {
        & patch --quiet --strip=0 "--directory=$source" "--input=$($patch.FullName)"
        if ($LASTEXITCODE -ne 0) { throw "the patch $($patch.Name) didn't apply ($LASTEXITCODE)" }
    }
    foreach ($folder in @('01_Packages', '02_Extra')) {
        $old = Join-Path $destination $folder
        if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }
    }

    $copied = 0
    $packages = [System.Collections.Generic.SortedDictionary[string, string]]::new()
    # The syntax files copied, by name, for the tests naming them
    $syntaxNames = @{}
    foreach ($file in Get-ChildItem -LiteralPath $source -Recurse -File -Filter '*.sublime-syntax') {
        $relative = [System.IO.Path]::GetRelativePath($source, $file.FullName).Replace('\', '/')
        if ($leftOut -notcontains $relative) { $syntaxNames[$file.Name] = $true }
    }
    foreach ($file in Get-ChildItem -LiteralPath $source -Recurse -File) {
        $relative = [System.IO.Path]::GetRelativePath($source, $file.FullName).Replace('\', '/')
        $name = $file.Name
        $isSyntax = $name.EndsWith('.sublime-syntax')
        $isTest = $name.StartsWith('syntax_test_')
        $isLicence = $name -match '^(LICEN[CS]E|COPYING)'
        if (-not ($isSyntax -or $isTest -or $isLicence)) { continue }
        if ($leftOut -contains $relative) { continue }
        if ($isTest) {
            $header = Get-Content -LiteralPath $file.FullName -TotalCount 1
            $named = if ($header -match '"([^"]+)"\s*\S*\s*$') { ($Matches[1] -split '/')[-1] } else { '' }
            if (-not $syntaxNames.ContainsKey($named)) { continue }
        }
        if (-not ($relative.StartsWith('01_Packages/') -or $relative.StartsWith('02_Extra/'))) { continue }
        $target = Join-Path $destination $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target
        $copied++
        if ($isLicence) {
            $package = Split-Path -Parent $relative
            $packages[$package.Replace('\', '/')] = $relative
        }
    }

    $notices = @(
        '# Notices'
        ''
        "The syntaxes in 01_Packages and 02_Extra are bat's ($Tag, https://github.com/sharkdp/bat), each under its own"
        'licence, kept beside it. 01_Packages is Sublime HQ''s Packages (https://github.com/sublimehq/Packages). The'
        'syntaxes in 02_Extra are from the projects bat names in its acknowledgements; where a package''s folder holds no'
        'licence, the syntax is bat''s, under bat''s licence (MIT OR Apache-2.0). 03_Ours is Fabric Syntax''s own'
        '(MIT OR Apache-2.0).'
        ''
        '| Package | Licence |'
        '| --- | --- |'
    )
    foreach ($entry in $packages.GetEnumerator()) {
        $notices += "| $($entry.Key) | $($entry.Value) |"
    }
    Set-Content -LiteralPath (Join-Path $destination 'NOTICES.md') -Value $notices
    Write-Host "Copied $copied files from bat $Tag into $destination."
}
finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Recurse -Force }
}
