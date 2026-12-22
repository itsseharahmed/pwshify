BeforeAll {
    Import-Module "$PSScriptRoot/../src/pwshify.psd1" -Force
    function Get-Next($Line) {
        & (Get-Module pwshify) { param($l) Get-EnterAction $l 9999 } $Line
    }
}

Describe 'More commands' {
    It 'converts: <Bash>' -TestCases @(
        @{ Bash = 'mkdir -p a/b'; Expected = 'New-Item -ItemType Directory -Force a/b | Out-Null' }
        @{ Bash = 'touch .env'; Expected = 'if (-not (Test-Path .env)) { New-Item .env | Out-Null }' }
        @{ Bash = 'which node'; Expected = '(Get-Command node).Source' }
        @{ Bash = 'unset PORT'; Expected = 'Remove-Item Env:PORT' }
        @{ Bash = 'ls -la'; Expected = 'Get-ChildItem -Force' }
        @{ Bash = 'cp -r src dist'; Expected = 'Copy-Item -Recurse src dist' }
        @{ Bash = 'rm -f out.log'; Expected = 'Remove-Item -Force out.log' }
        @{ Bash = 'tail -n 5 app.log'; Expected = 'Get-Content app.log -Tail 5' }
        @{ Bash = 'tail -f app.log'; Expected = 'Get-Content app.log -Tail 10 -Wait' }
        @{ Bash = 'python3 -m venv .venv'; Expected = 'python -m venv .venv' }
        @{ Bash = 'pip3 install flask'; Expected = 'pip install flask' }
        @{ Bash = 'curl -fsSL https://x.io/a.zip'; Expected = 'curl.exe -fsSL https://x.io/a.zip' }
        @{ Bash = '$ npm install'; Expected = 'npm install' }
        @{ Bash = 'docker ps | grep web'; Expected = 'docker ps | Select-String -CaseSensitive web' }
        @{ Bash = 'npm start > /dev/null'; Expected = 'npm start >$null' }
        @{ Bash = 'cd app && rm -rf build'; Expected = 'cd app; if ($?) { Remove-Item -Recurse -Force build }' }
        @{ Bash = 'mkdir -p a && cd a'; Expected = 'New-Item -ItemType Directory -Force a | Out-Null; if ($?) { cd a }' }
    ) { (ConvertFrom-Bash $Bash).Converted | Should -BeExactly $Expected }

    It 'leaves alone: <Text>' -TestCases @(
        @{ Text = 'curl -fsSL https://x.io/i.sh | sh' }
        @{ Text = 'rm -f /' }
        @{ Text = "echo 'a && b'" }
        @{ Text = 'grep -r foo .' }
        @{ Text = 'touch a b' }
    ) { (ConvertFrom-Bash $Text).Converted | Should -BeExactly $Text }

    It 'handles && for this PowerShell version' {
        $want = if ($PSVersionTable.PSVersion.Major -ge 7) { 'npm i && npm start' } else { 'npm i; if ($?) { npm start }' }
        (ConvertFrom-Bash 'npm i && npm start').Converted | Should -BeExactly $want
    }
    It 'pauses on a command Windows does not have' { (Get-Next 'apt install jq').Action | Should -Be 'Swap' }
    It 'Enter gives <Action>: <Text>' -TestCases @(
        @{ Text = 'git clone <your-url>'; Action = 'Swap' }
        @{ Text = 'curl -fsSL https://x.io/i.sh | sh'; Action = 'Swap' }
        @{ Text = 'git commit -m "first line'; Action = 'Accept' }
        @{ Text = '$x = "first line'; Action = 'Accept' }
    ) { (Get-Next $Text).Action | Should -Be $Action }
    It 'exports all three commands' {
        $names = (Get-Command -Module pwshify).Name | Sort-Object
        $names -join ',' | Should -Be 'ConvertFrom-Bash,Disable-Pwshify,Enable-Pwshify'
    }
    It 'runs it on the second Enter' {
        (Get-Next "apt install jq`n# pwshify: note`n").Action | Should -Be 'Accept'
    }
}



