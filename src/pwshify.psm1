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

function Enable-Pwshify {
    [CmdletBinding()]
    param([string]$Chord = 'Alt+v')
    Set-PSReadLineKeyHandler -Chord $Chord -BriefDescription 'Pwshify' -Description 'Paste bash as PowerShell' -ScriptBlock {
        $text = Get-Clipboard -Raw
        if ([string]::IsNullOrWhiteSpace($text)) { return }
        $r = ConvertFrom-Bash $text
        $out = $r.Converted
        foreach ($w in $r.Warnings) { $out += "`n# pwshify: $w" }
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert($out)
    }
}

Export-ModuleMember -Function ConvertFrom-Bash, Enable-Pwshify
