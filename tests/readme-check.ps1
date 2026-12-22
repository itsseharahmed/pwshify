Import-Module "$PSScriptRoot/../src/pwshify.psd1" -Force
$ErrorActionPreference = 'Stop'

function Test-Parses([string]$Text) {
    $tokens = $null; $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$tokens, [ref]$errors)
    return $errors.Count -eq 0
}

$block = '(?ms)^[ \t]*```[ \t]*(bash|sh|shell|zsh|console)\b[^\n]*\n(.*?)^[ \t]*```'
$rows = foreach ($lang in 'python', 'javascript', 'typescript', 'go') {
    $url = "https://api.github.com/search/repositories?q=language:$lang&sort=stars&per_page=100"
    $found = 0
    foreach ($repo in (Invoke-RestMethod $url).items) {
        if ($found -ge 25) { break }
        try {
            $link = "https://raw.githubusercontent.com/$($repo.full_name)/HEAD/README.md"
            $text = (Invoke-WebRequest $link -UseBasicParsing).Content
        } catch { continue }
        $blocks = [regex]::Matches($text, $block)
        if ($blocks.Count -eq 0) { continue }
        $found++
        Write-Host "$lang $found/25 $($repo.full_name)"
        foreach ($b in $blocks) {
            $body = $b.Groups[2].Value -replace '\\\r?\n\s*', ' '
            $lines = @($body -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^#' })
            $prompted = @($lines | Where-Object { $_ -match '^\$\s' })
            if ($prompted.Count -or $b.Groups[1].Value -eq 'console') { $lines = $prompted }
            foreach ($line in $lines) {
                $r = ConvertFrom-Bash $line
                $parses = Test-Parses $r.Converted
                $status = if ($r.Changed -and -not $parses) { 'BUG: bad conversion' }
                    elseif ($r.Changed) { 'converted' }
                    elseif ($r.Warnings) { 'flagged' }
                    elseif (-not $parses) { 'missed' }
                    else { 'unchanged' }
                [pscustomobject]@{ Repo = $repo.full_name; Status = $status; Bash = $line; Result = $r.Converted }
            }
        }
    }
}

$rows | Export-Csv "$PSScriptRoot/../readme-check.csv" -NoTypeInformation -Encoding UTF8
"`nRepos: $(@($rows.Repo | Sort-Object -Unique).Count)   Commands: $(@($rows).Count)"
$rows | Group-Object Status | Sort-Object Count -Descending | Format-Table Count, Name -AutoSize
'Bad conversions and misses (first 25):'
$rows | Where-Object Status -match 'BUG|missed' | Select-Object -First 25 | ForEach-Object { "[$($_.Status)] $($_.Bash)" }
"`nMost common first words left unchanged:"
$rows | Where-Object Status -eq 'unchanged' | Group-Object { ($_.Bash -split '\s+')[0] } |
    Sort-Object Count -Descending | Select-Object -First 25 | Format-Table Count, Name -AutoSize
