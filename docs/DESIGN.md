# Design

## Goal

Make a pasted bash command work in PowerShell, or leave it alone.

## Flow

clipboard -> detect bash -> apply rules -> show warnings -> insert at prompt

## Principles

1. **Never execute.** Only insert text.
2. **Wrong is worse than nothing.** If unsure, do not convert.
3. **No network and no AI.** Same input, same output.
4. **Valid PowerShell passes through unchanged.**

## Rules

Each rule is one function with a name, a match test, a conversion and an
optional warning. Every rule needs tests for:

- a normal case
- quoted text, which must not be changed by mistake
- a PowerShell command that must be left alone

## Not in scope

- Full bash scripts, loops and functions
- sed, awk and grep
- Running commands through WSL

## v0.1 is done when

- All five rules pass their tests on PowerShell 5.1 and 7
- It has been run on commands from 100 popular READMEs
- Results are published: converted, left alone, wrong
- Zero wrong conversions involve deleting files
