# Privacy Policy

**Effective date:** 2026-12-10
**Applies to:** the Correl8 software and the Correl8 plugin for Claude Code.

## The short version

Correl8 runs on your own infrastructure: on-premises, in your own cloud, or
air-gapped. The Correl8 plugin for Claude Code connects your Claude Code
session to your own Correl8 instance. Neither the software nor the plugin sends
data to Correl8, and neither collects analytics or telemetry for us.

## 1. Who we are

"Correl8", "we" and "us" mean Correl8 (https://correl8.co). "You" means the
person or organization installing or using the software or the plugin.

## 2. The Correl8 software

**Where it runs.** Wherever you install it. Everything it processes, including
security findings, cases, indicators, comments, approvals, audit entries and
the credentials of the people who use it, is stored in the database you
operate. We have no access to it.

**What it sends to us.** Nothing. The software does not contact Correl8 during
installation or operation. It performs no update checks, sends no crash
reports to us, and carries no analytics.

**Outbound connections you configure.** Correl8 connects only to services you
configure, each off until you turn it on:

- the model provider or providers you choose, which receive the prompts and
  context Correl8's agents send them;
- the integrations you enable, such as your SIEM, EDR, ticketing or
  threat-intelligence services;
- an OpenTelemetry collector or an error-reporting service, only when you set
  one;
- the `/mcp` surface, which is closed until an operator opens it and accepts
  only credentials you mint.

**Your role.** For personal data processed by your Correl8 instance, you or
your organization are the data controller.

## 3. The Correl8 plugin for Claude Code

**What it is.** A set of skill files and one MCP server entry. It contains no
executable code and runs no server. Claude Code asks you for two values: the
address of your Correl8 instance and a credential you minted there.

**Where the data goes.** Data flows in exactly two directions:

1. between Claude Code and the Correl8 instance you configured;
2. into your Claude Code session, and from there to the model provider your
   Claude Code uses, under that provider's own policy. If you route Claude Code
   to a model inside your own environment, the data stays inside it.

The plugin sends nothing to Correl8 and contains no analytics, telemetry or
tracking.

**What it stores.** Nothing. Claude Code keeps the Correl8 address in its
plugin settings and the credential in the platform's secure storage.

**Revoking access.** An operator of your Correl8 instance can close the MCP
surface or revoke a credential at any time.

## 4. Data we do receive

We receive personal data only when you send it to us directly, for example by
email. We use it only to respond to you and to support your deployment.

## 5. Your rights

Requests about data held in a Correl8 instance go to the operator of that
instance. For data you sent us directly, you may ask us to correct or delete
it. Depending on where you live, you may have further rights under data
protection law, and we will honor them.

## 6. Changes

We may update this policy as the software changes. Material changes are noted
in [CHANGELOG.md](../../CHANGELOG.md).

## 7. Contact

Privacy questions and security reports: **info@correl8.co**
