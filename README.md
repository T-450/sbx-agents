# sbx-agents

Docker Sandboxes (`sbx`) kits that run GitHub Copilot CLI in a microVM with a pinned binary,
shared instructions, custom agents, skills and a command guard. Credentials stay on the host: the
sandbox only sees placeholders, and sbx's proxy adds the real token on the way out.

## Kits

| Kit | Kind | What it adds |
|---|---|---|
| `kits/copilot-pin` | mixin on Docker's `copilot` | A pinned, checksum-verified Copilot CLI release (stable or prerelease) that replaces the agent's `copilot` |
| `kits/copilot-layer` | mixin on Docker's `copilot` | `~/.copilot/copilot-instructions.md`, the `spec-reviewer` agent, five vendored skills, a `preToolUse` guard (cc-safety-net plus a `--no-verify` rulebook) and a `userPromptSubmitted` hook (session goals, interaction-pattern cues) |

Everything the layer installs lives root-owned under `/opt/sbx-agents/` and is linked into
`~/.copilot`. sbx's own `agent-context` capability is not used: it writes the profile beside the
workspace, where Copilot does not read it.

## Use

One-time host setup:

```console
$ sbx secret set github --command 'gh auth token'
$ sbx secret set copilot --command 'gh auth token'
```

Approve both services in `~/.config/sbx/credentials.yaml` (`copilot` on the Copilot API hosts,
`github` on `api.github.com`). Copilot checks its token on `api.github.com` first, so both are needed.
Classic `ghp_` tokens are refused by Copilot; `gh`'s OAuth token works.

Then, from a project folder, with these defaults in `~/.sbxenv.yaml`:

```yaml
schemaVersion: "1"
agent: copilot
workspace: ${{ env.projectDir }}
kits:
  - ./Projects/sbx-agents/kits/copilot-pin
  - ./Projects/sbx-agents/kits/copilot-layer
sandboxOptions:
  memory: 4g
  skills: "off"
```

```console
$ sbx env run
```

Kits apply when a sandbox is created: after changing a kit, `sbx rm copilot-<folder>` and run again.
Where the host `docker` cannot build kits (Podman), set `SBX_KIT_BUILDER=sandbox`.

Shared goals for a project go in `.sbx-agents/goals.md` at its root (10 lines at most); the
context hook shows them on the first prompt of each session.

## Update

- `tools/update-pins` moves the pinned versions in the kit descriptors (Copilot: the newer of npm
  `prerelease` and `latest`; Node LTS; cc-safety-net with its integrity). `--check` exits 1 when a pin
  is behind.
- Skills are copied unchanged from upstream at the commit in
  `kits/copilot-layer/layer/skills/SOURCES.md`; update by copying the same paths at a newer commit
  and reviewing the diff.

## Verified (sbx 0.55.0, Copilot 1.0.123-0)

In a sandbox created from both kits: Copilot quotes the layer's instructions; a real `git reset
--hard` tool call is denied by the guard; `git commit --no-verify` is denied, `git commit -am` and
`git push -n` pass; the context hook's goals and pattern cue reach the model; `--agent
spec-reviewer` loads; `copilot skill list` shows the five skills and `/grill-me` runs.
