$script:V = '(?:''[^'']*''|"[^"]*"|[^\s''";&|]*)'
$script:P = '[\w.][\w./-]*'
$script:Chain = '&&(?=(?:[^''"]|''[^'']*''|"[^"]*")*$)'
$script:Dots = '(^|/)\.{1,2}(/|$)'

function ConvertTo-PSValue([string]$Raw) {
    if ($Raw -cmatch '^''[^'']*''$') { return $Raw }
    if ($Raw -cmatch '^"[^"$`\\]*"$') { return $Raw }
    if ($Raw -cmatch '^"(?:[^"$`\\]|\$HOME(?![\w:]))*"$') { return $Raw }
    if ($Raw -cmatch '^(?:~|\$HOME)(?<r>/[\w./-]*)?$') { return '"$HOME' + $Matches.r + '"' }
    if ($Raw -cmatch '^[\w./:@%+,=-]*$') { return '"' + $Raw + '"' }
    return $null
}

function Test-Plain($Items) {
    return -not ($Items | Where-Object { $_ -notmatch "^$P$" })
}

function Convert-BashCommand([string]$Line, $Warnings) {
    if ($Line -cmatch '^(?<l>.+?)\s*\|\s*grep\s+(?<i>-i\s+)?(?<p>''[\w .-]+''|"[\w .-]+"|[\w.][\w.-]*)\s*$') {
        $case = if ($Matches.i) { '' } else { '-CaseSensitive ' }
        return $Matches.l + ' | Select-String ' + $case + $Matches.p
    }
    if ($Line -cmatch "^\s*export\s+(?<n>[A-Za-z_]\w*)=(?<v>$V)\s*$") {
        $name = $Matches.n
        $value = ConvertTo-PSValue $Matches.v
        if ($null -ne $value) { return '$env:' + $name + ' = ' + $value }
    }
    if ($Line -cmatch "^\s*export\s+(?<a>[A-Za-z_]\w*=$V(?:\s+[A-Za-z_]\w*=$V)+)\s*$") {
        $sets = @(foreach ($m in [regex]::Matches($Matches.a, "(?<n>[A-Za-z_]\w*)=(?<v>$V)")) {
            $value = ConvertTo-PSValue $m.Groups['v'].Value
            if ($null -eq $value) { $null } else { '$env:' + $m.Groups['n'].Value + ' = ' + $value }
        })
        if ($sets -notcontains $null) { return $sets -join '; ' }
    }
    if ($Line -cmatch '^\s*mkdir\s+-p\s+(?<t>~/[\w./-]+)\s*$') {
        return 'New-Item -ItemType Directory -Force ' + $Matches.t + ' | Out-Null'
    }
    if ($Line -cmatch '^\s*unset\s+(?<n>[A-Za-z_]\w*)\s*$') { return 'Remove-Item Env:' + $Matches.n }
    if ($Line -cmatch '^\s*(?:source|\.)\s+(?<p>[\w.][\w./-]*)/bin/activate\s*$') {
        $path = ($Matches.p -replace '^\./', '') -replace '/', '\'
        return '.\' + $path + '\Scripts\Activate.ps1'
    }
    if ($Line -cmatch '^\s*rm\s+-(?<f>rf|fr|f)\s+(?<t>.+?)\s*$') {
        $verb = if ($Matches.f -eq 'f') { 'Remove-Item -Force ' } else { 'Remove-Item -Recurse -Force ' }
        $targets = @($Matches.t -split '\s+')
        if ((Test-Plain $targets) -and -not ($targets -match $Dots)) {
            $Warnings.Add('this permanently deletes files')
            return $verb + ($targets -join ', ')
        }
    }
    if ($Line -cmatch '^\s*mkdir\s+-p\s+(?<t>.+?)\s*$') {
        $targets = @($Matches.t -split '\s+')
        if (Test-Plain $targets) {
            return 'New-Item -ItemType Directory -Force ' + ($targets -join ', ') + ' | Out-Null'
        }
    }
    if ($Line -cmatch "^\s*touch\s+(?<t>$P)\s*$") {
        $t = $Matches.t
        return 'if (-not (Test-Path ' + $t + ')) { New-Item ' + $t + ' | Out-Null }'
    }
    if ($Line -cmatch "^\s*cp\s+-[rR]\s+(?<a>$P)\s+(?<b>$P)\s*$") {
        $a = $Matches.a; $b = $Matches.b
        if ($a -notmatch $Dots) { return "Copy-Item -Recurse $a $b" }
    }
    if ($Line -cmatch "^\s*ls\s+-(?<o>[lah]+)(?:\s+(?<p>$P))?\s*$") {
        $force = if ($Matches.o -cmatch 'a') { ' -Force' } else { '' }
        $path = if ($Matches.p) { ' ' + $Matches.p } else { '' }
        return 'Get-ChildItem' + $force + $path
    }
    if ($Line -cmatch "^\s*head\s+-n?\s*(?<n>\d+)\s+(?<p>$P)\s*$") {
        return 'Get-Content ' + $Matches.p + ' -TotalCount ' + $Matches.n
    }
    if ($Line -cmatch "^\s*tail\s+-n?\s*(?<n>\d+)\s+(?<p>$P)\s*$") {
        return 'Get-Content ' + $Matches.p + ' -Tail ' + $Matches.n
    }
    if ($Line -cmatch "^\s*tail\s+-f\s+(?<p>$P)\s*$") { return 'Get-Content ' + $Matches.p + ' -Tail 10 -Wait' }
    if ($Line -cmatch '^\s*which\s+(?<p>[\w.-]+)\s*$') { return '(Get-Command ' + $Matches.p + ').Source' }
    if ($Line -cmatch '^\s*curl\s+(?:-[fsSLokOXHdIiv]+\s|--[a-z]|https?://)') {
        if ($Line.Contains("'") -and $Line.Contains('"')) {
            $Warnings.Add('check the quotes: Windows may read them differently')
            return $Line
        }
        return $Line -creplace '^\s*curl', 'curl.exe'
    }
    if ($Line -cmatch "^\s*(?<a>(?:[A-Za-z_]\w*=$V\s+)+)(?<c>\S.*)$") {
        $command = $Matches.c
        $ok = $true
        $sets = foreach ($m in [regex]::Matches($Matches.a, "(?<n>[A-Za-z_]\w*)=(?<v>$V)")) {
            $value = ConvertTo-PSValue $m.Groups['v'].Value
            if ($null -eq $value) { $ok = $false; break }
            '$env:' + $m.Groups['n'].Value + ' = ' + $value
        }
        if ($ok) {
            $Warnings.Add('the variable stays set for this session')
            return (@($sets) + (Convert-BashCommand $command $Warnings)) -join '; '
        }
    }
    $Line = $Line -creplace '^\s*(python|pip)3(?=\s)', '$1'
    if ($Line -notmatch '[''"]') { $Line = $Line -replace '>\s*/dev/null', '>$$null' }
    if ($Line -cmatch '^\s*(export\s|source\s|rm\s+-r?f|[A-Za-z_]\w*=\S)') {
        $Warnings.Add('looks like bash, but not safe to convert, so left as is')
    } elseif ($Line -cmatch '^\s*(?<t>sudo|apt|apt-get|brew|chmod|chown|sed|awk|grep|touch|which|unset|ln|xargs|head|tail|wget|eval|read|ulimit|dnf|pacman|yay|systemctl)\s') {
        $Warnings.Add($Matches.t + ' may not work in PowerShell, so left as is')
    }
    return $Line
}

function Convert-RawLine([string]$Line, $Warnings) {
    if ($Line -match '^\s*#') { return $Line }
    $original = $Line
    $note = ''
    if ($Line -match '^(?<c>(?:[^''"#]|''[^'']*''|"[^"]*"|(?<=\S)#)*?)(?<n>\s+#.*)$') {
        $note = $Matches.n
        $Line = $Matches.c
    }
    $bare = $Line -replace '''[^'']*''|"[^"]*"', ''
    $why = if ($bare -match '[''"]') { 'this command continues on the next line, so left as is' }
        elseif ($bare -cmatch '\|\s*(?:sudo\s+)?(?:ba|z)?sh\b|<\(') { 'this may run a script straight from the internet, so left as is' }
        elseif ($bare -match '<(?=\S)[^<>|&]*\S>') { 'replace the <...> parts first' }
        elseif ($bare -match '<') { 'PowerShell does not support < input, so left as is' }
        elseif ($bare -match '(^|&&|;)\s*\[\[?\s') { 'this is a bash check, so left as is' }
    if ($why) { $Warnings.Add($why); return $original }

    $Line = $Line -replace '^\s*\$\s+(?=[A-Za-z./])', ''
    $parts = @([regex]::Split($Line, $Chain) | ForEach-Object { $_.Trim() })
    if ($parts.Count -eq 1) { return (Convert-BashCommand $Line $Warnings) + $note }
    if ($parts -contains '') { return $original }
    $done = @(foreach ($part in $parts) { Convert-BashCommand $part $Warnings })
    if ($done -cmatch '^(sudo|apt|apt-get|brew)\s|^rm\s+-\w*f') { return $original }
    $same = ($done -join "`n") -ceq ($parts -join "`n")
    if ($same -and $PSVersionTable.PSVersion.Major -ge 7) { return $Line + $note }
    $out = $done[-1]
    for ($i = $done.Count - 2; $i -ge 0; $i--) { $out = $done[$i] + '; if ($?) { ' + $out + ' }' }
    return $out + $note
}
function Convert-BashLine([string]$Line, $Warnings) {
    $out = Convert-RawLine $Line $Warnings
    if ($out -ceq $Line) { return $Line }
    $tokens = $null; $problems = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($out, [ref]$tokens, [ref]$problems)
    if ($problems.Count -eq 0) { return $out }
    $Warnings.Add('could not convert this safely, so left as is')
    return $Line
}
function ConvertFrom-Bash {
    [CmdletBinding()]
    param([Parameter(Mandatory, ValueFromPipeline)][string]$Text)
    process {
        $warnings = New-Object System.Collections.Generic.List[string]
        $clean = $Text.Trim() -replace '\r\n', "`n"
        if ($clean -match '@[''"][ \t]*(\n|$)') {
            return [pscustomobject]@{ Converted = $clean; Changed = $false; Warnings = @() }
        }
        $joined = $clean -replace '[ \t]+\\\n[ \t]*', ' '
        $lines = foreach ($l in ($joined -split '\n')) { Convert-BashLine $l $warnings }
        $result = $lines -join "`n"
        [pscustomobject]@{
            Converted = $result
            Changed   = $result -cne $clean
            Warnings  = @($warnings)
        }
    }
}

$script:LastPause = [datetime]::MinValue

function Get-ReviewText($Result) {
    $out = $Result.Converted
    foreach ($w in $Result.Warnings) { $out += "`n# pwshify: $w" }
    return $out
}

function Get-EnterAction([string]$Line, [double]$MsSincePause) {
    if ($MsSincePause -lt 500) { return @{ Action = 'NewLine' } }
    if ([string]::IsNullOrWhiteSpace($Line)) { return @{ Action = 'Accept' } }
    if ($Line -match '[ \t]\\\z') { return @{ Action = 'NewLine' } }
    $first = ($Line.Trim() -split '\s+')[0]
    if ($first -in 'export', 'source' -and (Get-Command $first -ErrorAction Ignore)) {
        return @{ Action = 'Accept' }
    }
    $r = ConvertFrom-Bash $Line
    if (-not $r.Changed) {
        $known = $first -ne 'rm' -and -not ($r.Warnings -match 'replace the|< input|bash check|internet') -and (Get-Command $first -ErrorAction Ignore)
        if (-not $r.Warnings -or $known -or $Line -match '# pwshify:|<#' -or $r.Warnings -match 'continues on') {
            return @{ Action = 'Accept' }
        }
    }
    return @{ Action = 'Swap'; Text = (Get-ReviewText $r) + "`n" }
}

function Enable-Pwshify {
    [CmdletBinding()]
    param([string]$Chord = 'Alt+v', [switch]$PasteKeyOnly)

    Set-PSReadLineKeyHandler -Chord $Chord -BriefDescription 'Pwshify' -Description 'Paste bash as PowerShell' -ScriptBlock {
        $text = Get-Clipboard -Raw
        if ([string]::IsNullOrWhiteSpace($text)) { return }
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert((Get-ReviewText (ConvertFrom-Bash $text)))
    }
    if ($PasteKeyOnly) { return }

    Set-PSReadLineKeyHandler -Chord Enter -BriefDescription 'PwshifyEnter' -Description 'Convert bash before running' -ScriptBlock {
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        try {
            $next = Get-EnterAction $line ([datetime]::Now - $script:LastPause).TotalMilliseconds
        } catch {
            $next = @{ Action = 'Accept' }
        }
        if ($next.Action -eq 'Accept') {
            [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
            return
        }
        if ($next.Action -eq 'Swap') {
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace(0, $line.Length, $next.Text)
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($next.Text.Length)
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::AddLine()
        }
        $script:LastPause = [datetime]::Now
    }
}

function Disable-Pwshify {
    [CmdletBinding()]
    param([string]$Chord = 'Alt+v')
    Remove-PSReadLineKeyHandler -Chord $Chord
    Set-PSReadLineKeyHandler -Chord Enter -Function AcceptLine
}

Export-ModuleMember -Function ConvertFrom-Bash, Enable-Pwshify, Disable-Pwshify





