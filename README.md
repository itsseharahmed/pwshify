# pwshify

**Paste bash. Get plain PowerShell.** Works on the version already on your PC.

> Status: early development. Not on the PowerShell Gallery yet.

## The problem

Most setup docs are written for bash. In PowerShell, `export`, `source` and
trailing `\` line breaks fail with confusing errors.

## How it works

1. Copy a command from any README.
2. Paste it into PowerShell as usual and press Enter.
3. pwshify swaps in the PowerShell version and waits.
4. Read it, then press Enter again to run it.

```
Copied:  export POSTGRES_PORT=6024
Prompt:  $env:POSTGRES_PORT = "6024"
```

## Try it

```powershell
git clone https://github.com/itsseharahmed/pwshify.git
cd pwshify
Import-Module .\src\pwshify.psd1
Enable-Pwshify
```

Turn it off with `Disable-Pwshify`. **Alt+V** converts as you paste. To use a different key: `Enable-Pwshify -Chord 'Ctrl+b'`

## What it converts

| Bash | PowerShell |
|---|---|
| Lines ending in `\` | One joined line |
| `export PORT=6024` | `$env:PORT = "6024"` |
| `source .venv/bin/activate` | `.\.venv\Scripts\Activate.ps1` |
| `PORT=1 npm start` | `$env:PORT = "1"; npm start` |
| `rm -rf build` | `Remove-Item -Recurse -Force build` |

`PORT=1 npm start` sets the variable for one command in bash. In the converted
version it stays set for the session, and pwshify tells you so.

## Safety

- Never runs a converted command until you press Enter a second time.
- Leaves text unchanged when it is not sure, and says why.
- Refuses risky deletes such as `rm -rf /`, `rm -rf ..` and `rm -rf $DIR`.
- Does not replace or override any PowerShell command.
- Works offline. Your clipboard is never sent anywhere.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- PSReadLine 2.0+

## Need full bash scripts?

pwshify only handles commands you paste. For loops, `grep`, `awk` and whole
scripts, use WSL, Git Bash or [PsBash](https://github.com/standardbeagle/ps-bash).

## Contributing

Found a command that converts badly? Open an issue with the original command
and what you expected.

## Also converts (0.3.0)

| Bash | What pwshify does |
|---|---|
| `a && b` | Runs `b` only if `a` worked, including on 5.1 |
| `mkdir -p`, `touch`, `cp -r`, `rm -f` | Uses the PowerShell version |
| `ls -la`, `head -n`, `tail -n`, `tail -f` | Uses the PowerShell version |
| `which`, `unset`, `\| grep word` | Uses the PowerShell version |
| `python3`, `pip3`, `curl` | `python`, `pip`, `curl.exe` |
| `$ npm install` | Removes the copied `$` |
| `curl ... \| sh` | Never converted |

Works in Windows PowerShell 5.1 and PowerShell 7, not Command Prompt.
## Tested on real READMEs

I tested pwshify on 2,520 commands from 199 popular GitHub repos, in two rounds.
Round one found 15 bad conversions, which I fixed. Round two used new repos, and
5 of 153 conversions were still not valid PowerShell.

So pwshify now checks its own output. If the result is not valid PowerShell, it
leaves your command alone and warns you. Valid does not always mean it does the
same thing, so read the result before you press Enter again.
## License

MIT



