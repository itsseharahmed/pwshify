# PasteRight

Paste Mac and Linux commands into PowerShell and get the Windows version.

> Status: early development. Not on the PowerShell Gallery yet.

## The problem

Most setup docs are written for bash. In PowerShell, `export`, `source` and
trailing `\` line breaks fail with confusing errors.

## How it works

1. Copy a command from any README.
2. Press **Alt+V** in PowerShell.
3. PasteRight puts the converted command on your prompt.
4. You read it and press Enter. **Nothing runs automatically.**

```
Copied:  export POSTGRES_PORT=6024
Prompt:  $env:POSTGRES_PORT = "6024"
```

## Planned for v0.1

| Bash | PowerShell |
|---|---|
| Lines ending in `\` | One joined line |
| `export PORT=6024` | `$env:PORT = "6024"` |
| `source .venv/bin/activate` | `.\.venv\Scripts\Activate.ps1` |
| `PORT=1 npm start` | `$env:PORT = "1"; npm start` |
| `rm -rf build` | `Remove-Item -Recurse -Force build` (with a warning) |

`PORT=1 npm start` sets the variable for one command in bash. The converted
version keeps it for the whole session, and PasteRight tells you so.

## Safety

- Never runs a command for you.
- Leaves text unchanged when it is not sure, and says why.
- Works offline. Your clipboard is never sent anywhere.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- PSReadLine 2.0+

## Contributing

Found a command that converts badly? Open an issue with the original command
and what you expected.

## License

MIT
