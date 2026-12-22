@'
# pwshify

**Paste bash. Get plain PowerShell.** Works on the version already on your PC.

> Status: early development. Not on the PowerShell Gallery yet.

## The problem

Most setup docs are written for bash. In PowerShell, `export`, `source` and
trailing `\` line breaks fail with confusing errors.

## How it works

1. Copy a command from any README.
2. Press **Alt+V** in PowerShell.
3. pwshify puts the converted command on your prompt.
4. You read it and press Enter. **Nothing runs automatically.**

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

To use a different key: `Enable-Pwshify -Chord 'Ctrl+b'`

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

- Never runs a command for you.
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

## License

MIT
