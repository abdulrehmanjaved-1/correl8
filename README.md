<p align="center">
  <img src="docs/design/console/assets/logos/correl8-wordmark-on-dark.png" alt="Correl8" width="240">
</p>

# Correl8

**Your SOC, run by agents. Governed by you.**

Correl8 is agentic SOC automation that runs on the SIEM you already have. A team
of AI agents triages, investigates and responds to your alerts around the
clock, and every one of them works inside limits you set: what it may see, what
it may propose, and what it may do on its own. Nothing leaves those limits, and
everything it does lands on an audit trail you can forward to your SIEM.

Correl8 is built by Splunk-certified architects with OT security depth. It runs
on-premises, in your own cloud, or fully air-gapped.

---

## The agents

Six agents cover the work of a SOC shift:

| Agent | What it does |
|---|---|
| **Triage** | Reads each new alert, scores it, enriches it from your tools, and closes the noise or opens a case. |
| **Investigation** | Works a case end to end: builds the timeline, pivots across your SIEM, EDR, identity and cloud sources, and writes a verdict with its evidence and its gaps. |
| **OT context** | Knows your site: zones, assets, crown jewels and the plant systems nobody may touch. Every other agent reads its context before acting. |
| **Response** | Proposes containment (block, disable, isolate, quarantine) and carries it out only within the tier you granted. |
| **Detection tuning** | Measures your rule coverage against ATT&CK, finds gaps and noisy rules, and proposes changes. |
| **Reporting** | Writes shift handovers, case summaries and compliance reports from what the other agents did. |

Behind them sit specialists the six call on: threat hunting, correlation,
forensics, ATT&CK mapping, threat intelligence, malware and network analysis,
and compliance. Every agent is a readable manifest in
[`core/agents/manifests/`](core/agents/manifests/), and you can add your own
from the console.

## Four autonomy tiers

You decide how far each agent and each workflow may go, and you can change it
at any time:

| Tier | What the agent may do |
|---|---|
| **Observes** | Read your data and write its findings. Nothing else. |
| **Recommends** | Propose an action with its reasoning and evidence. A person decides. |
| **Acts after approval** | Prepare the action and carry it out once a person approves it. Four-eyes approval is available. |
| **Acts within rules** | Act on its own for the action classes, confidence floors and case priorities you allowed. Anything outside them waits for a person. |

The system may lower its own autonomy when its track record slips. Only a
person can raise it.

**Guardrails that always apply:**

- **Kill switch.** One **Stop** halts every agent and every pending act at
  once, from the console or the API.
- **Protected assets.** Declare crown jewels and OT systems; any act on them is
  held for a person, whatever the tier.
- **Audit trail to your SIEM.** Every read, proposal, approval and act is
  recorded with who or what did it, and forwarded over syslog. See
  [docs/audit-trail.md](docs/audit-trail.md).

---

## Architecture at a glance

```
┌──────────────────────────────────────────────────────────────────┐
│  Correl8 console (web)  ·  Chat  ·  Desktop app  ·  /mcp clients  │
└──────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌──────────────────────────────────────────────────────────────────┐
│  API (Python / FastAPI)                                           │
│  Findings · Cases · Approvals · Autonomy · Detections · Audit      │
└──────────────────────────────────────────────────────────────────┘
                │ runs (Redis queue)                 ▲ backend tools
                ▼                                    │
┌──────────────────────────────────────────────────────────────────┐
│  Agent layer (TypeScript)                                         │
│  Workflows: compose · investigate · root cause · hunt             │
└──────────────────────────────────────────────────────────────────┘
        │ model calls                       │ tool calls
        ▼                                   ▼
┌──────────────────────────┐  ┌────────────────────────────────────┐
│  LLM gateway             │  │  Integrations (MCP)                │
│  Anthropic · OpenAI ·    │  │  SIEM · EDR · cloud · identity ·   │
│  Vertex · local models   │  │  intel · ticketing · chat · OT     │
└──────────────────────────┘  └────────────────────────────────────┘

  PostgreSQL: findings, cases, approvals, runs, settings, audit trail
  SOC daemon (optional): 24/7 alert collection and auto-triage
  Medic (optional): watches Correl8's own health
```

- **Your SIEM stays the source of truth.** Correl8 reads alerts from Splunk,
  Microsoft Sentinel, Elastic, OpenSearch, Wazuh and others, and
  queries them during an investigation. It is not a log store.
- **Integrations use MCP**, an open standard. The catalogue is
  [`mcp-config.json`](mcp-config.json); enable and configure each one under
  **Settings → Integrations**.
- **Workflows are Markdown files** (`WORKFLOW.md`) under
  [`core/workflows/definitions/`](core/workflows/definitions/). Edit them, or
  build your own from the Workflows screen.
- **Any model you approve.** Anthropic, OpenAI, Google Vertex, or a local model
  for air-gapped sites.

### Project layout

```
core/            Shared Python library: agents, integrations, workflows, storage
services/
  api/           FastAPI backend
  agent/         TypeScript agent layer
  daemon/        24/7 alert collection and auto-triage
  worker/        LLM worker
  medic/         Self-monitoring
clients/
  web/           Console (React)
  desktop/       Desktop app
  claude-code/   Claude Code client
tools/mcp/       Correl8's own MCP server
infra/           Docker Compose, Helm chart, database init
docs/            Operator guides
```

---

## Quick start

Prerequisites: **Docker** (running), **Node.js 20+**, and **Git**. You do not
need a system Python: `start.sh` provisions the pinned version with
[uv](https://docs.astral.sh/uv/).

```bash
./start.sh
```

`start.sh` creates `.env` from `env.example`, generates per-install secrets in
`~/.correl8`, starts PostgreSQL, Redis and the LLM gateway in Docker, prepares
the database, and launches the API, the agent layer and the console.

| Service | Address |
|---|---|
| Console | http://localhost:6988 |
| API | http://localhost:6987 |
| API reference (only with `DEV_MODE=true`) | http://localhost:6987/docs |

On the first visit, create the admin account. While no account exists, the API
prints a one-time setup code in the terminal; enter it on the setup screen. No
default password ships.

Useful variants:

```bash
./start.sh -d          # also run the SOC daemon (24/7 alert collection)
./start.sh secrets     # print the exports Compose needs, start nothing
./shutdown_all.sh      # stop everything
```

Then, in the console:

1. **Settings → AI models**: add a model provider (or a local model).
2. **Settings → Integrations**: connect your SIEM and the tools agents may use.
3. **Settings → Alert collection**: choose which sources agents start from.
4. **Settings → Limits & autonomy**: set the autonomy tier and limits.

### Other ways to run

- **Server / VM (Docker, recommended):** `deploy/compose.sh build` then
  `deploy/compose.sh up`. Step-by-step guide: [docs/deploy.md](docs/deploy.md).
- **Kubernetes:** the Helm chart is in
  [`infra/helm/correl8/`](infra/helm/correl8/); its README covers values,
  secrets, external PostgreSQL and Redis, ingress and backups.
- **Air-gapped:** use Compose or Helm with images loaded from your own
  registry and a local model. See "Running with no route out" in
  [docs/upgrading.md](docs/upgrading.md#running-with-no-route-out).
- **Windows:** run inside WSL2 (Ubuntu) with Docker Desktop's WSL integration
  on, and clone into the Linux home, not under `/mnt/c`.

---

## Configuration

- **[`env.example`](env.example)** lists every environment setting with its
  default. `start.sh` copies it to `.env` on first run.
- **Secrets** (JWT key, database and Redis passwords) live in owner-only files
  in `~/.correl8`, never in `.env`. Provider keys and integration credentials
  belong in the console's encrypted store.
- **HTTPS.** Sign-in cookies are `Secure` by default
  (`CORREL8_COOKIE_SECURE=true`); put TLS in front of the console for anything
  beyond `localhost`. Set `CORREL8_CONSOLE_HOSTNAME` to enable security keys.
- **Daemon intent.** [`INTENT.md`](INTENT.md) declares what the SOC daemon may
  do unattended, and Correl8 reports any drift from it.

### Operator guides

| Guide | Contents |
|---|---|
| [Upgrading](docs/upgrading.md) | Schema upgrades, restore points, Helm upgrades, air-gapped operation |
| [Audit trail](docs/audit-trail.md) | What the trail records and where copies go |
| [Acts](docs/acts.md) | How an agent's act is proposed, approved and carried out |
| [Break-glass accounts](docs/break-glass.md) | Local sign-in when single sign-on is required and the identity provider is down |
| [Compromise recovery](docs/compromise-recovery.md) | A key-compromise recovery plan to fill in for your site |
| [Security keys](docs/security-keys.md) | WebAuthn, hostnames and internal CAs |
| [MCP OAuth](docs/mcp-oauth.md) | Signing hosted clients in to the `/mcp` surface |
| [Operator endpoints](docs/operator-endpoints.md) | API routes with no console screen |
| [HTTP push](docs/http-push.md) · [HTTP feed](docs/http-feed.md) | Pushing alerts to Correl8, and connecting a detection service by HTTPS |
| [Telemetry](docs/telemetry.md) · [Metrics endpoint](docs/metrics-endpoint.md) | OpenTelemetry and Prometheus |
| [Medic](docs/medic/enable.md) | Turning on self-monitoring, and [what it keeps](docs/medic/data-handling.md) |
| [Claude Code client](clients/claude-code/README.md) | Working Correl8 from a Claude Code session |
| [SECURITY.md](SECURITY.md) | Reporting a vulnerability, hardening checklist |
| [VERSIONING.md](VERSIONING.md) | What stays stable between releases |
| [CHANGELOG.md](CHANGELOG.md) | Release history |

---

## Support

Questions, deployments and partnerships: **info@correl8.co** ·
[correl8.co](https://correl8.co)

For a support request, attach the redacted bundle from
`sh scripts/correl8-support/correl8-support.sh`; it uploads nothing and lists
what it left out.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE),
[NOTICE](NOTICE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
