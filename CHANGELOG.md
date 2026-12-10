# Changelog

All notable changes to Correl8 are recorded here. Correl8 follows
[semantic versioning](https://semver.org/); [VERSIONING.md](VERSIONING.md) says
what stays stable between releases.

## 1.0.0 — initial Correl8 release (2026-12-10)

The first release of Correl8: agentic SOC automation on the SIEM you already
run, governed by you.

### Agents

- Six agents for the work of a SOC shift: **Triage**, **Investigation**,
  **OT context**, **Response**, **Detection tuning** and **Reporting**, backed
  by specialists for hunting, correlation, forensics, ATT&CK mapping, threat
  intelligence, malware and network analysis, and compliance.
- Custom agents built from the console, and workflows written as Markdown
  `WORKFLOW.md` files.

### Governance

- Four autonomy tiers: **Observes**, **Recommends**, **Acts after approval**
  and **Acts within rules**, per agent and per workflow. The system may lower
  its own autonomy; only a person can raise it.
- Kill switch (**Stop**) that halts every agent and pending act.
- Protected assets: acts on declared crown jewels and OT systems are held for
  a person.
- Four-eyes approval, and an append-only audit trail forwarded to your SIEM.
- Declared daemon intent ([INTENT.md](INTENT.md)) with drift reporting.

### Platform

- Integrations over MCP for SIEM, EDR/XDR, cloud, identity, threat
  intelligence, sandboxes, ticketing, chat and paging.
- Alert collection from Splunk, Microsoft Sentinel, Elastic, OpenSearch,
  Wazuh and more, with a 24/7 SOC daemon.
- Correl8's own `/mcp` server and a Claude Code client.
- Deploy with `./start.sh`, Docker Compose, Helm, or the desktop app;
  on-premises, in your own cloud, or air-gapped with a local model.
- Medic self-monitoring, OpenTelemetry traces and Prometheus metrics.
- Sign-in with MFA, security keys and single sign-on; break-glass accounts.
