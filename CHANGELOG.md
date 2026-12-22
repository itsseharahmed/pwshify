# Changelog

## 0.4.2

- Fix `Disable-Pwshify` not being available

## 0.4.1

- Check every conversion and leave the command alone if the result is not valid PowerShell
- Handle trailing comments, `export A=1 B=2`, `$HOME` and `~/` paths
- Pause on placeholders like `<your-url>`, `<` input, bash checks and piped install scripts
- Fix bad conversions found by testing on 199 real READMEs
## 0.3.0

- Convert `&&` chains and common file, search and Python commands
- Pause with a note on commands that may not work in PowerShell
- Leave `curl ... | sh` alone
## 0.2.0

- Convert bash when you press Enter, then wait for a second Enter
- Stop fast pastes from confirming themselves
- Add Disable-Pwshify

## 0.1.0

- Convert line breaks, export, source, inline variables and rm -rf
- Alt+V to paste as PowerShell



