# The Claude Code client for Correl8

Work your team's Correl8, the agentic SOC that runs on the SIEM you already have, from a Claude Code session.

It works in Claude Code: the terminal, the IDE extensions, and the Code tab of the Claude desktop app. In the Claude chat app the skills load but have no connection to Correl8, because chat reaches a server only at a fixed public address and your Correl8 has none.

## What it adds to Claude Code

Claude Code alone can reason about a log you paste into it. It holds no cases, no record of last week's hunt, and no view of what a colleague concluded. Correl8 holds those, and this client brings them into the session:

- **A SOC behind the session.** Investigations and hunts run in Correl8, on its agents and the integrations your Correl8 already has, not in the session's context. The session starts a run, steers it, and reads its conclusion with citations and declared gaps.
- **Work shared with colleagues.** Cases, hunts, runs and verdicts live in Correl8. A colleague opens the same case from their own session, reads what you concluded, and builds on it.
- **Memory across runs.** A new run begins with what earlier runs concluded about the same entities, whoever started them, within the limits of restricted cases.
- **Your controls.** Each call runs under the analyst's own credential and role and is recorded on Correl8's audit trail under that person. A session cannot approve an action; approval stays with a person in the console.

## What it is

A Claude Code plugin, named `correl8`, that works your own Correl8 from a Claude Code session. It holds no logic: an MCP entry that points at your Correl8's `/mcp` surface under a credential you minted, and eight short skills.

Correl8's kernel does the work. The session starts investigations and hunts, steers them and reads what they conclude, with their citations and declared gaps. Correl8 enforces role, the autonomy ceiling and approvals, and records every call on its audit trail under the credential's person, the same as the console.

| Skill | What it does | Tools it uses |
|---|---|---|
| `/correl8:status` | Does Correl8 answer for this credential | `list_findings` |
| `/correl8:queue` | Open findings and cases | `list_findings`, `list_cases` |
| `/correl8:case <id>` | One case and its evidence | `get_case`, `get_case_iocs`, `get_case_comments` |
| `/correl8:investigate <case id>` | Start an investigation run, steer it, read its conclusion once it ends | `list_workflows`, `list_operator_agents`, `start_run`, `send_directive`, `get_run` |
| `/correl8:hunt <case id> <hypothesis>` | Start a hunt the same way | the same, and `list_completed_hunts` |
| `/correl8:waiting` | What waits on a person, and reject one | `get_run`, `list_approval_actions`, `get_approval_action`, `reject_action` |
| `/correl8:trail` | The audit trail | `list_audit_entries` |
| `/correl8:build <description>` | Build a new custom agent or edit a saved one: draft, check, try on a past case, save (an edit is refused if someone saved it since), and route it off | `get_agent_starter`, `get_operator_agent`, `check_agent`, `try_agent`, `get_run`, `get_case`, `save_agent`, `preview_route`, `save_route`, `list_commands` |

## Open the surface and mint a credential

The `/mcp` surface is off on a fresh install. Open it and mint a credential in either of two ways:

- **From the console:** Settings → Integrations, turn on **Correl8 MCP server**, then mint a credential for yourself.
- **From the shell**, on the host that runs Correl8, with no console needed:

  ```bash
  # in the Correl8 checkout, inside the backend's environment (./start.sh runs it on the host)
  TOKEN=$(venv/bin/python -m core.auth.mcp_token <username>)
  # or, where the backend runs in its container
  TOKEN=$(docker compose -f infra/docker/docker-compose.yml exec -T backend python -m core.auth.mcp_token <username>)
  ```

  This opens the surface if it is closed and prints the token once. Both acts go on the trail.

The credential acts as its person, with that person's role. Reading the trail (`/correl8:trail`) needs an Admin, Manager or auditor; an analyst's credential is refused it.

## Install

Install from the Correl8 release you run, so the skills match its tools. From the root of that checkout or unpacked release:

```bash
claude plugin marketplace add "$PWD"
claude plugin install correl8@correl8
```

Claude Code then asks for two values: your Correl8's address (for example `http://localhost:6987`, without `/mcp`) and the credential. The credential is marked sensitive, so Claude Code keeps it in the platform's secure store. No file in the plugin holds an address or a secret. Change either later with `/plugin` → correl8 → configure, then run `/correl8:status`.

## Sign in with OAuth instead of a token

If your Correl8 has OAuth turned on for the surface ([OAuth on the MCP surface](../../docs/mcp-oauth.md)), Claude Code can connect from the URL alone: it identifies itself to Correl8 (by its client ID metadata document, or by registering), opens Correl8's consent page in your browser, and keeps the tokens it is given. There is no credential to mint or paste.

The plugin's entry always sends the credential as an `Authorization` header, and Claude Code does not attempt OAuth for a server whose `Authorization` header is set, even to an empty value. So for OAuth:

1. Install the plugin as above for its skills, and leave the credential unset. Without it, the plugin starts no server of its own.
2. Add Correl8's server yourself, without a header, and sign in:

   ```bash
   claude mcp add --transport http correl8 https://correl8.example.com/mcp
   claude mcp login correl8   # or /mcp in a session → correl8 → Authenticate
   ```

3. Approve "Connect Claude Code (correl8)?" on Correl8's consent page. `claude mcp list` then shows `correl8` as connected, and the skills use it.

The connection appears in Correl8 under your API tokens, marked "Connected app", and ends when you revoke it there. A personal token remains the way in for headless and scripted use.

## What it cannot do

**Approve from the session.** Over `/mcp`, `approve_action` leaves the action pending, and `send_directive` with `approve`, `reject` or `benign` does not answer a run's checkpoint. Approving happens in Correl8's Approvals. The credential is a personal API token, though, and it also reaches Correl8's HTTP API as its holder: if that person holds `ai_decisions.approve`, `POST /api/v1/approvals/{id}/approve` with the token approves the action. Four-eyes still applies. A proposal from the session (`create_approval_action`) is recorded as that person's, so with four-eyes on, someone else must approve it. Rejecting works from the session.

## Privacy: where the data goes

Tool results enter the Claude Code session, and so reach whichever model provider that session uses. For many setups that is a provider outside your environment. If you route Claude Code to a model inside your own boundary, the data stays inside it end to end. Nothing calls Correl8 and nothing is hosted: the plugin talks only to the Correl8 address you enter.

The surface is off until an operator opens it, and an operator can close it or revoke a credential at any time.

The full statement is Correl8's [privacy policy](PRIVACY.md); use of the plugin is under the [terms of use](TERMS.md).
