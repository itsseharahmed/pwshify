BeforeAll { Import-Module "$PSScriptRoot/../src/pwshify.psd1" -Force }

Describe 'Found in real READMEs' {
    It 'converts: <Bash>' -TestCases @(
        @{ Bash = 'npm i && python3 a.py   # then: x && y'; Expected = 'npm i; if ($?) { python a.py }   # then: x && y' }
        @{ Bash = 'source .venv/bin/activate  # go'; Expected = '.\.venv\Scripts\Activate.ps1  # go' }
        @{ Bash = 'export A=1 B=2'; Expected = '$env:A = "1"; $env:B = "2"' }
        @{ Bash = 'export P="$HOME/x"'; Expected = '$env:P = "$HOME/x"' }
        @{ Bash = 'export P=~/x'; Expected = '$env:P = "$HOME/x"' }
        @{ Bash = 'mkdir -p ~/a/b'; Expected = 'New-Item -ItemType Directory -Force ~/a/b | Out-Null' }
        @{ Bash = 'rm -rf build # old'; Expected = 'Remove-Item -Recurse -Force build # old' }
    ) { (ConvertFrom-Bash $Bash).Converted | Should -BeExactly $Expected }

    It 'warns and leaves alone: <Text>' -TestCases @(
        @{ Text = 'git clone <your-url>' }
        @{ Text = 'bash <(curl -Ls https://x.io/i.sh)' }
        @{ Text = 'python3 a.py )' }
        @{ Text = 'app < in.txt' }
        @{ Text = '[ -n "$A" ] && echo hi' }
        @{ Text = "curl -X POST https://x.io -d '{" }
        @{ Text = 'sudo apt update && sudo apt install ffmpeg' }
    ) {
        $r = ConvertFrom-Bash $Text
        $r.Converted | Should -BeExactly $Text
        [bool]$r.Warnings | Should -BeTrue
    }
}

