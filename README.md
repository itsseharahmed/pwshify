# pwshify

**Paste bash. Get plain PowerShell.** Review it, then run it.

## Demo

![Pasting bash into PowerShell with pwshify](docs/demo.gif)

```
You paste:    export POSTGRES_PORT=6024
You get:      $env:POSTGRES_PORT = "6024"
```

## Install

```powershell
Install-Module pwshify -Scope CurrentUser
Import-Module pwshify
Enable-Pwshify
```

This turns pwshify on for the current window only. To turn it on every time you
open PowerShell, open your profile (a file PowerShell runs at startup):

```powershell
if (-not (Test-Path $PROFILE)) { New-Item $PROFILE -Force | Out-Null }
notepad $PROFILE
```

Add these two lines, then save:

```powershell
Import-Module pwshify
Enable-Pwshify
```

To turn it off, run `Disable-Pwshify`.

Works in Windows PowerShell 5.1 and PowerShell 7 with PSReadLine 2.0+. It does
not work in Command Prompt.

## The problem

Most setup docs are written for bash. In PowerShell, `export`, `source` and
trailing `\` line breaks fail with confusing errors.

## How it works

1. Copy a command from any README.
2. Paste it into PowerShell and press Enter.
3. pwshify swaps in the PowerShell version and waits.
4. Read it, then press Enter again to run it.

**Alt+V** converts as you paste. To use a different key:
`Enable-Pwshify -Chord 'Ctrl+b'`

## What it converts

| Bash | PowerShell |
|---|---|
| Lines ending in `\` | One joined line |
| `a && b` | Runs `b` only if `a` worked, including on 5.1 |
| `export PORT=6024` | `$env:PORT = "6024"` |
| `PORT=1 npm start` | `$env:PORT = "1"; npm start` |
| `unset PORT` | `Remove-Item Env:PORT` |
| `source .venv/bin/activate` | `.\.venv\Scripts\Activate.ps1` |
| `rm -rf build` | `Remove-Item -Recurse -Force build` |
| `mkdir -p`, `touch`, `cp -r`, `ls -la` | The PowerShell version |
| `head -n`, `tail -n`, `tail -f` | `Get-Content` |
| `which node` | `(Get-Command node).Source` |
| `... \| grep word` | `... \| Select-String -CaseSensitive word` |
| `python3`, `pip3`, `curl` | `python`, `pip`, `curl.exe` |
| `$ npm install` | `npm install` |

`PORT=1 npm start` sets the variable for one command in bash. In the converted
version it stays set for the session, and pwshify tells you so.

## Safety

- Never runs a converted command until you press Enter a second time.
- Checks its own output. If the result is not valid PowerShell, it leaves your
  command alone.
- Refuses risky deletes such as `rm -rf /`, `rm -rf ..` and `rm -rf $DIR`.
- Never converts `curl ... | sh`, which runs a script from the internet.
- Works offline. Your clipboard is never sent anywhere.

While it is on, pwshify handles the Enter key. If you have your own Enter key
binding, it is replaced.

## Tested on real READMEs

I tested pwshify on 2,520 commands from 199 popular GitHub repos, in two rounds.
Round one found 15 bad conversions, which I fixed. Round two used new repos, and
5 of 153 conversions were still not valid PowerShell. That is why pwshify now
checks its own output.

Valid does not always mean it does the same thing, so read the result before you
press Enter again.

## Limits

pwshify converts commands you paste, not whole scripts. For loops, functions,
`awk` or `sed`, use WSL or Git Bash.

## Contributing

Found a command that converts badly? Open an issue with the original command and
what you expected.

## License

MIT