# PowerShell/UpdateSyntaxes.ps1, run against a made-up bat repository in a temporary folder (cloned with -Source, so no
# network is needed), with the script copied into a made-up Fabric Syntax there, never this repo. It needs git and
# patch, as the script itself does. Run with PowerShell/TestScripts.ps1.

BeforeAll {
    $root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $temps = [System.Collections.Generic.List[string]]::new()

    function Write-File([string]$Dir, [string]$Path, [string]$Text) {
        $file = Join-Path $Dir $Path
        [void][System.IO.Directory]::CreateDirectory((Split-Path $file -Parent))
        [System.IO.File]::WriteAllText($file, $Text)
    }
    function Read-File([string]$Dir, [string]$Path) { [System.IO.File]::ReadAllText((Join-Path $Dir $Path)) }
    function Invoke-Git([string]$Dir, [string[]]$Arguments) {
        $output = & git -C $Dir @Arguments 2>&1
        if ($LASTEXITCODE) { throw "git $($Arguments -join ' ') failed: $output" }
    }
    function Get-Syntax([string]$Name, [string]$Line = 'a') {
        "%YAML 1.2`n---`nname: $Name`nscope: source.$($Name.ToLower())`ncontexts:`n  main:`n    - match: '$Line'`n      scope: keyword.x`n"
    }
    function New-Folder {
        $dir = [System.IO.Directory]::CreateTempSubdirectory('update-syntaxes-tests-').FullName
        if (-not $IsWindows) { $dir = (& realpath $dir) }
        $temps.Add($dir)
        $dir
    }
    <# A made-up bat at tag v9.9.9: syntaxes, their tests, a licence, and patches, one of them skipped by the script #>
    function New-Bat {
        $bat = New-Folder
        $syntaxes = 'assets/syntaxes'
        Write-File $bat "$syntaxes/01_Packages/Foo/Foo.sublime-syntax" (Get-Syntax 'Foo')
        Write-File $bat "$syntaxes/01_Packages/Foo/syntax_test_foo.foo" "# SYNTAX TEST `"Packages/Foo/Foo.sublime-syntax`"`na`n# <- keyword`n"
        Write-File $bat "$syntaxes/01_Packages/Foo/syntax_test_gone.foo" "# SYNTAX TEST `"Packages/Gone/Gone.tmLanguage`"`n"
        Write-File $bat "$syntaxes/01_Packages/Foo/LICENSE.txt" "Foo's licence`n"
        Write-File $bat "$syntaxes/01_Packages/Foo/README.md" "Not copied`n"
        Write-File $bat "$syntaxes/02_Extra/PowerShell.sublime-syntax" (Get-Syntax 'PowerShell')
        Write-File $bat "$syntaxes/02_Extra/CSV/CSV.sublime-syntax" (Get-Syntax 'CSV')
        Write-File $bat "$syntaxes/02_Extra/syntax_test_csv.csv" "# SYNTAX TEST `"CSV.sublime-syntax`"`n"
        Write-File $bat "$syntaxes/03_Other/Other.sublime-syntax" (Get-Syntax 'Other')
        # bat's patches: one applied, and one the script skips, which would fail if it weren't (its file isn't there)
        Write-File $bat 'assets/patches/Foo.sublime-syntax.patch' "--- syntaxes/01_Packages/Foo/Foo.sublime-syntax`n+++ syntaxes/01_Packages/Foo/Foo.sublime-syntax`n@@ -6 +6 @@`n-    - match: 'a'`n+    - match: 'b'`n"
        Write-File $bat 'assets/patches/Markdown.sublime-syntax.patch' "--- syntaxes/01_Packages/Markdown/Markdown.sublime-syntax`n+++ syntaxes/01_Packages/Markdown/Markdown.sublime-syntax`n@@ -1 +1 @@`n-x`n+y`n"
        foreach ($arguments in @('init', '-q'), @('config', 'user.email', 'tests@example.com'), @('config', 'user.name', 'Tests'), @('config', 'commit.gpgsign', 'false'), @('add', '-A'), @('commit', '-q', '-m', 'bat'), @('tag', 'v9.9.9')) {
            Invoke-Git $bat $arguments
        }
        $bat
    }
    <# A made-up Fabric Syntax with the script, an old syntax of bat's, our own, and our own patch #>
    function New-Library {
        $dir = New-Folder
        Write-File $dir 'PowerShell/UpdateSyntaxes.ps1' (Read-File $root 'PowerShell/UpdateSyntaxes.ps1')
        Write-File $dir 'syntaxes/01_Packages/Old/Old.sublime-syntax' (Get-Syntax 'Old')
        Write-File $dir 'syntaxes/03_Ours/Ours.sublime-syntax' (Get-Syntax 'Ours')
        Write-File $dir 'patches/syntax_test_foo.foo.patch' "--- 01_Packages/Foo/syntax_test_foo.foo`n+++ 01_Packages/Foo/syntax_test_foo.foo`n@@ -3 +3 @@`n-# <- keyword`n+# <- keyword.x`n"
        $dir
    }
    function Invoke-Update([string]$Dir, [string[]]$Arguments) {
        $output = & pwsh -NoProfile -NonInteractive -File (Join-Path $Dir 'PowerShell/UpdateSyntaxes.ps1') @Arguments 2>&1
        [pscustomobject]@{ Code = $LASTEXITCODE; Output = ($output -join "`n") }
    }
}

AfterAll {
    foreach ($dir in $temps) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe 'UpdateSyntaxes.ps1' {
    It "copies bat's syntaxes, their tests and licences, patched, and leaves out what it says" {
        $bat = New-Bat
        $dir = New-Library
        $result = Invoke-Update $dir @('-Tag', 'v9.9.9', '-Source', "file://$bat")
        $result.Code | Should -Be 0 -Because $result.Output
        $out = Join-Path $dir 'syntaxes'
        Read-File $out '01_Packages/Foo/Foo.sublime-syntax' | Should -Match "match: 'b'" -Because "bat's patch is applied"
        Read-File $out '01_Packages/Foo/syntax_test_foo.foo' | Should -Match '<- keyword\.x' -Because 'our own patch is applied'
        Read-File $out '01_Packages/Foo/LICENSE.txt' | Should -BeExactly "Foo's licence`n"
        Test-Path -LiteralPath (Join-Path $out '01_Packages/Foo/syntax_test_gone.foo') | Should -BeFalse -Because 'its syntax is no .sublime-syntax copied'
        Test-Path -LiteralPath (Join-Path $out '01_Packages/Foo/README.md') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $out '02_Extra/PowerShell.sublime-syntax') | Should -BeFalse -Because 'ours takes its place'
        Test-Path -LiteralPath (Join-Path $out '02_Extra/CSV/CSV.sublime-syntax') | Should -BeTrue
        Test-Path -LiteralPath (Join-Path $out '02_Extra/syntax_test_csv.csv') | Should -BeFalse -Because "it doesn't describe the syntax bundled"
        Test-Path -LiteralPath (Join-Path $out '03_Other') | Should -BeFalse -Because 'only 01_Packages and 02_Extra are copied'
        Test-Path -LiteralPath (Join-Path $out '01_Packages/Old') | Should -BeFalse -Because "bat's folders are replaced"
        Read-File $out '03_Ours/Ours.sublime-syntax' | Should -BeExactly (Get-Syntax 'Ours')
        Read-File $out 'NOTICES.md' | Should -Match ([regex]::Escape('| 01_Packages/Foo | 01_Packages/Foo/LICENSE.txt |'))
    }

    It "leaves the syntaxes as they were when bat can't be cloned at the tag" {
        $bat = New-Bat
        $dir = New-Library
        $result = Invoke-Update $dir @('-Tag', 'v0.0.1', '-Source', "file://$bat")
        $result.Code | Should -Not -Be 0
        $result.Output | Should -Match 'git clone of bat v0\.0\.1 failed'
        Read-File $dir 'syntaxes/01_Packages/Old/Old.sublime-syntax' | Should -BeExactly (Get-Syntax 'Old')
    }
}
