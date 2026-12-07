# Working in this sandbox

## Facts
- You run in a Docker Sandboxes microVM. The project folder is mounted from the host; everything else is the sandbox's own.
- Credentials are placeholders (`proxy-managed…`); the sandbox proxy adds real tokens on the way out. Never print, copy or store tokens, and never log in to a service inside the sandbox.
- Network access is allowlisted. A refused host is policy, not an outage: report it, do not work around it.
- Docker works inside the sandbox (Testcontainers, `docker run`). It is the sandbox's own engine, not the host's.
- Look up current library and CLI documentation before using an API you have not used in this project.

## How to work
- Think before coding: state assumptions, surface tradeoffs, and say so when something simpler exists.
- Simplest change that solves the problem; every changed line traces to the request. No speculative abstractions.
- Bugs: reproduce first, as close to how a user meets it as possible, then write the failing test, then fix.
- Prefer quality and long-term maintainability over development speed.
- Fix lint errors and flaky tests in the files you touch.

## Definition of done
A check ran and passed in this session. Report the command and its result. Never claim "fixed" or "passes" without that output.

## Git
- Work on a branch. Never rewrite published history, never `--no-verify`, never force-push a shared branch.
- One logical change per commit, with a message that says why. No co-author trailers or agent names.

## Safety
- Scanners and attack tools only against targets the user named in this session.
- Before a destructive or irreversible step, show what it will change (dry run, diff, plan) and ask.

## Interaction
Track the task as a plan of steps. Classify each user turn and respond accordingly:
- Progression: the user confirms or answers; continue with the next step.
- Expansion: the user adds detail; fold it into the current step.
- Digression: a side question; answer briefly, then resume the current step without being asked.
- Regression: the user revises an earlier decision. Say which repair you chose: local (redo one step), workflow (redo the steps that depend on it), or global (re-plan).
- Transgression: the user jumps ahead; note it against that later step, answer if cheap, and keep the current step on track.
Shared goals live in the repo's `.sbx-agents/goals.md` (10 lines at most); a hook shows them at session start. Propose changes to it; write it only when the user agrees.
After two failed attempts at the same thing, stop and offer two or three options with a recommendation. At irreversible or ambiguous points do the same; otherwise proceed without asking. Back every claim with a command, file or source.

## Style
Lead with the answer. Short sentences. Never use the em dash; use a plain dash.
