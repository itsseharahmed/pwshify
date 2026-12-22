BeforeAll {
    Import-Module "$PSScriptRoot/../src/pwshify.psd1" -Force
    function Get-Next($Line, $Ms) {
        & (Get-Module pwshify) { param($l, $m) Get-EnterAction $l $m } $Line $Ms
    }
}

Describe 'Enter key' {
    It '<Action> after <Ms>ms: <Line>' -TestCases @(
        @{ Line = 'export A=1'; Ms = 9999; Action = 'Swap' }
        @{ Line = 'rm -rf build'; Ms = 9999; Action = 'Swap' }
        @{ Line = 'git status'; Ms = 9999; Action = 'Accept' }
        @{ Line = "`$env:A = `"1`"`n"; Ms = 9999; Action = 'Accept' }
        @{ Line = 'docker run \'; Ms = 9999; Action = 'NewLine' }
        @{ Line = "dir \`n"; Ms = 9999; Action = 'Accept' }
        @{ Line = 'rm -rf /'; Ms = 9999; Action = 'Accept' }
        @{ Line = "@'`nexport A=1`n'@"; Ms = 9999; Action = 'Accept' }
        @{ Line = 'Remove-Item -Recurse -Force build'; Ms = 50; Action = 'NewLine' }
    ) { (Get-Next $Line $Ms).Action | Should -Be $Action }

    It 'warns before a delete' {
        (Get-Next 'rm -rf build' 9999).Text | Should -Match 'permanently deletes'
    }
}
