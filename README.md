# sbx-agents

Docker Sandboxes (`sbx`) kits that run GitHub Copilot CLI and the Pi coding agent in a microVM with
pinned binaries; Copilot also gets shared instructions, custom agents, skills and a command guard. Credentials stay on the host: the
sandbox only sees placeholders, and sbx's proxy adds the real token on the way out.

## Kits

| Kit | Kind | What it adds |
|---|---|---|
| `kits/copilot-pin` | mixin on Docker's `copilot` | A pinned, checksum-verified Copilot CLI release (stable or prerelease) that replaces the agent's `copilot` |
| `kits/copilot-layer` | mixin on Docker's `copilot` | `~/.copilot/copilot-instructions.md`, the `spec-reviewer` agent, five vendored skills, a `preToolUse` guard (cc-safety-net plus a `--no-verify` rulebook) and a `userPromptSubmitted` hook (session goals, interaction-pattern cues) |
| `kits/copilot-agents` | set (workload) | Docker's `sbx/copilot` workload with both mixins, as one image |
| `kits/pi-pin` | mixin (any workload) | A pinned, checksum-verified Pi release at `/usr/local/bin/pi`; sets `PI_OFFLINE` so Pi skips its pi.dev checks |
| `kits/pi-azure` | mixin on `pi` | Pi's `azure` provider on an Azure OpenAI / Foundry resource named by the `azureResource` arg, with the key injected by sbx's proxy and optional startup models |
| `kits/pi-agents` | set (workload) | Docker's `sbx/shell` workload with `pi-pin`, opening Pi in interactive sessions |

CI publishes each kit to `ghcr.io/t-450/sbx-agents/<kit>` (linux/amd64 and arm64) on every change to
`main`, tagged `sha-<commit>` and `latest`, and signs it with `sbx kit sign` (keyless, this repo's
workflow identity).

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

Allow the source once: `sbx settings set kit.allowedSources '["docker.io/","dhi.io/","ghcr.io/t-450/"]'`.
Then run the set directly:

```console
$ sbx run --memory 4g ghcr.io/t-450/sbx-agents/copilot-agents:latest
```

Or, to get a sandbox named `copilot-<folder>` for every project with plain `sbx env run`, put these
defaults in `~/.sbxenv.yaml`:

```yaml
schemaVersion: "1"
agent: copilot
workspace: ${{ env.projectDir }}
kits:
  - ghcr.io/t-450/sbx-agents/copilot-pin:latest
  - ghcr.io/t-450/sbx-agents/copilot-layer:latest
sandboxOptions:
  memory: 4g
  skills: "off"
```

`kit.shortcuts.copilot` can't make plain `sbx run copilot` use the set: sbx requires the shortcut's
kit to be named `copilot`, and a set by that name collides with Docker's `copilot` workload.

Verify a signature by digest (sbx 0.55 fails with `invalid reference` on a `:tag` after checking it):

```console
$ sbx kit verify ghcr.io/t-450/sbx-agents/copilot-agents@sha256:<digest> \
    --certificate-identity https://github.com/T-450/sbx-agents/.github/workflows/publish.yml@refs/heads/main \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

Kits apply when a sandbox is created: after a new release, `sbx rm copilot-<folder>` and run again.
To try a local change, pass the kit directory to `--kit`; where the host `docker` cannot build kits
(Podman), set `SBX_KIT_BUILDER=sandbox`.

### Pi

Docker ships no Pi agent, so `pi-pin` composes onto any workload: `pi-agents` (Docker's shell) for a
Pi-only sandbox, or Docker's `copilot` workload for both agents in one sandbox.

For Azure OpenAI, store the resource's key as the `azure-openai` service with a host-side helper
(absolute path, outside any workspace) and bind it to the resource's host in
`~/.config/sbx/credentials.yaml`:

```console
$ sbx secret set azure-openai --command /abs/path/print-azure-key --refresh 24h
```

```yaml
bindings:
  azure-openai:
    apiKey:
      domains:
        - <resource>.openai.azure.com
```

Then add `pi-azure` with its args. Pi sends the model ID as the deployment name, so the deployments
must carry the models' own names (`gpt-6.1-sol`, not `my-sol`):

```console
$ sbx run ghcr.io/t-450/sbx-agents/pi-agents:latest \
    --kit ghcr.io/t-450/sbx-agents/pi-azure:latest \
    --kit-arg azureResource=<resource> --kit-arg piModel=gpt-6.1-sol \
    --kit-arg piModels=gpt-6.1-sol,gpt-6-luna
```

In the sandbox `AZURE_OPENAI_API_KEY` holds only a sentinel; the proxy sets the real `api-key`
header for that one host. `pi-azure`'s args are prefixed because a bare `--kit-arg model=...` would
also reach Docker's copilot workload, which declares its own `model`.

Shared goals for a project go in `.sbx-agents/goals.md` at its root (10 lines at most); the
context hook shows them on the first prompt of each session.

## Update

- `tools/update-pins` moves the pinned versions in the kit descriptors (Copilot: the newer of npm
  `prerelease` and `latest`; Pi: the latest GitHub release; Node LTS; cc-safety-net with its
  integrity; the sets' `sbx/copilot` and `sbx/shell` workload tags). `--check` exits 1 when a pin
  is behind.
- Skills are copied unchanged from upstream at the commit in
  `kits/copilot-layer/layer/skills/SOURCES.md`; update by copying the same paths at a newer commit
  and reviewing the diff.

## Verified (sbx 0.55.0, Copilot 1.0.123-0)

Sandboxes from the published set and from the published mixins start with the pin and the layer,
and Copilot answers through the injected credentials. In a sandbox created from both kits:
Copilot quotes the layer's instructions; a real `git reset --hard` tool call is denied by the
guard; `git commit --no-verify` is denied, `git commit -am` and `git push -n` pass; the context
hook's goals and pattern cue reach the model; `--agent spec-reviewer` loads; `copilot skill list`
shows the five skills and `/grill-me` runs.

## Verified (sbx 0.55.0, Pi 1.8.0)

From local kit directories: `shell` + `pi-pin` + `pi-azure` builds (the pin checks
`pi --version`), the sandbox sees only the sentinel key, and `pi -p` answers on `gpt-6.1-sol` (the
`piModel` default) and `gpt-6-luna` through the proxy. Docker's `copilot` workload with the published
Copilot mixins plus `pi-pin` and `pi-azure` runs both agents in one sandbox. `pi-agents`'
interactive launch is not verified yet: the set needs the mixins published first.
