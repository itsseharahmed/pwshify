BeforeAll { Import-Module "$PSScriptRoot/../src/pwshify.psd1" -Force }

Describe 'ConvertFrom-Bash' {
    It 'converts: <Bash>' -TestCases @(
        @{ Bash = "docker run \`n  -p 1:1 \`n  img"; Expected = 'docker run -p 1:1 img' }
        @{ Bash = 'export PORT=6024'; Expected = '$env:PORT = "6024"' }
        @{ Bash = 'export MSG="hi there"'; Expected = '$env:MSG = "hi there"' }
        @{ Bash = 'source .venv/bin/activate'; Expected = '.\.venv\Scripts\Activate.ps1' }
        @{ Bash = 'PORT=1 npm start'; Expected = '$env:PORT = "1"; npm start' }
        @{ Bash = 'A=1 B=2 npm start'; Expected = '$env:A = "1"; $env:B = "2"; npm start' }
        @{ Bash = 'rm -rf build dist'; Expected = 'Remove-Item -Recurse -Force build, dist' }
    ) { (ConvertFrom-Bash $Bash).Converted | Should -BeExactly $Expected }

    It 'leaves alone: <Text>' -TestCases @(
        @{ Text = 'export PATH=$HOME/bin:$PATH' }
        @{ Text = 'rm -rf /' }
        @{ Text = 'rm -rf ..' }
        @{ Text = 'rm -rf ~' }
        @{ Text = 'rm -rf $DIR' }
        @{ Text = '$env:PORT = "1"' }
        @{ Text = "echo 'export A=1'" }
        @{ Text = "cd C:\temp\`ndir" }
    ) { (ConvertFrom-Bash $Text).Converted | Should -BeExactly $Text }
}
