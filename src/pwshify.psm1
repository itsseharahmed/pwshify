$script:V = '(?:''[^'']*''|"[^"]*"|[^\s''";&|]*)'

function ConvertTo-PSValue([string]$Raw) {
    if ($Raw -cmatch '^''[^'']*''$') { return $Raw }
    if ($Raw -cmatch '^"[^"$`\\]*"$') { return $Raw }
    if ($Raw -cmatch '^[\w./:@%+,=-]*$') { return '"' + $Raw + '"' }
    return $null
}

function Convert-BashLine([string]$Line, $Warnings) {
    if ($Line -cmatch "^\s*export\s+(?<n>[A-Za-z_]\w*)=(?<v>$V)\s*$") {
        $name = $Matches.n
        $value = ConvertTo-PSValue $Matches.v
        if ($null -ne $value) { return '$env:' + $name + ' = ' + $value }
    }
    if ($Line -cmatch '^\s*(?:source|\.)\s+(?<p>[\w.][\w./-]*)/bin/activate\s*$') {
        $path = ($Matches.p -replace '^\./', '') -replace '/', '\'
        return '.\' + $path + '\Scripts\Activate.ps1'
    }
    if ($Line -cmatch '^\s*rm\s+-(?:rf|fr)\s+(?<t>.+?)\s*$') {
        $targets = $Matches.t -split '\s+'
        $unsafe = $targets | Where-Object {
            $_ -notmatch '^[\w.][\w./-]*$' -or $_ -match '(^|/)\.{1,2}(/|$)'
        }
        if (-not $unsafe) {
            $Warnings.Add('this permanently deletes files')
            return 'Remove-Item -Recurse -Force ' + ($targets -join ', ')
        }
    }
    if ($Line -cmatch "^\s*(?<a>(?:[A-Za-z_]\w*=$V\s+)+)(?<c>\S.*)$") {
        $command = $Matches.c
        $sets = foreach ($m in [regex]::Matches($Matches.a, "(?<n>[A-Za-z_]\w*)=(?<v>$V)")) {
            $value = ConvertTo-PSValue $m.Groups['v'].Value
            if ($null -eq $value) { $sets = $null; break }
            '$env:' + $m.Groups['n'].Value + ' = ' + $value
        }
        if ($sets) {
            $Warnings.Add('the variable stays set for this session')
            return (@($sets) + (Convert-BashLine $command $Warnings)) -join '; '
        }
    }
    if ($Line -cmatch '^\s*(export\s|source\s|rm\s+-rf|[A-Za-z_]\w*=\S)') {
        $Warnings.Add('looks like bash, but not safe to convert, so left as is')
    }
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
    if (-not $r.Changed) { return @{ Action = 'Accept' } }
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
