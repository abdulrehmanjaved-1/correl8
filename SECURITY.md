# Security Policy

Correl8 runs inside your security operations, so we treat a weakness in it as
seriously as one in your SIEM. This page says how to report one, what we cover,
and what to set before you run Correl8 anywhere real.

## Supported versions

| Version | Supported |
|---|---|
| 1.x (latest minor) | Yes: security fixes |
| Older minors in 1.x | Fixes on request for customers under a support agreement |

The `/api/v1` HTTP contract and the frozen tools on the `/mcp` surface are
stable within a major version. Every other route and MCP tool may change in
any minor release. [VERSIONING.md](VERSIONING.md) has the detail.

## Reporting a vulnerability

Email **info@correl8.co** with the subject line `SECURITY: <short summary>`.
Do not open a public ticket or post details anywhere public.

Please include:

- the Correl8 version (`VERSION`, or the image tag) and how it is deployed
  (`start.sh`, Compose, Helm, desktop app);
- the component affected and the steps to reproduce;
- the impact you could demonstrate: what an attacker gains, and from what
  starting position;
- any logs, requests or proof-of-concept code, with credentials removed.

## What happens next

| Step | Target |
|---|---|
| We acknowledge your report | 2 business days |
| We confirm or decline it, with a severity (CVSS v3.1) | 7 business days |
| Fix released for Critical and High | 30 days |
| Fix released for Medium and Low | Next scheduled release |

We keep you informed until the fix ships, credit you in the release notes if
you want to be credited, and agree a disclosure date with you. We ask you to
give us 90 days, or until a fix ships if sooner, before disclosing.

## Safe harbor

We will not pursue legal action against research done in good faith that
stays within this policy: test only against an instance you own or are
authorized to test, do not access or keep data that is not yours, do not
degrade service for others, and report what you find to us first.

## Scope

### In scope

Anything a Correl8 deployment runs:

- **Authentication and authorization**: sign-in, sessions and cookies, roles,
  token revocation, CSRF, MFA and security keys.
- **The API**: injection, SSRF, path traversal, IDOR, missing authorization,
  unsafe deserialization.
- **The agent and LLM layer**: prompt injection that escalates into real
  capability, such as an unapproved tool call, a bypass of the autonomy tier
  or the approval gate, an act on a protected asset, or exfiltration of
  secrets or of restricted case data. Getting an agent to write wrong or
  impolite text is not in scope.
- **Integrations and the `/mcp` surface**: credential leakage into logs or
  agent context, command injection into a spawned server, TLS verification
  that can be disabled silently.
- **Secret handling**: the encrypted store, the files under `~/.correl8`, the
  Helm secret plumbing, and anything that writes a credential in cleartext.
- **Data layer**: SQL injection, migrations, and case-isolation failures.
- **Console**: XSS, CSRF, token storage, and cross-user data leaks.
- **Deployment artifacts**: Dockerfiles, Compose files and the Helm chart:
  container privilege escalation, an unauthenticated service exposed by a
  default, a secret baked into an image.
- **The kill switch and the audit trail**: anything that stops the kill switch
  from halting agents, or lets an act go unrecorded or a record be rewritten.

### Out of scope

- `DEV_MODE=true` bypassing authentication. That is its purpose; it is off by
  default and the backend refuses it when `ENVIRONMENT=production`.
- Placeholder values in `env.example`.
- Findings that need a configuration this page already calls unsafe.
- Vulnerabilities in a product Correl8 integrates with (report them to that
  vendor). If Correl8's own client mishandles that product's credential or
  response, that is in scope.
- Scanner output with no demonstrated impact, missing hardening headers with
  no exploit path, and outdated dependencies with no reachable vulnerability.
- Volumetric denial of service and social engineering. LLM cost amplification
  that defeats Correl8's guardrails *is* in scope.

## Hardening your deployment

Most incidents we expect to see are configuration, not code. Before you run
Correl8 anywhere real:

- Keep `DEV_MODE=false` and set a real `JWT_SECRET_KEY`.
- Keep per-install database passwords. `./start.sh` and `./start.sh secrets`
  generate all three; on Helm, set your own.
- Terminate TLS in front of the API and the console, and keep
  `CORREL8_COOKIE_SECURE=true`.
- Do not expose the API port (6987) to the internet.
- Keep provider keys and integration credentials in the console's encrypted
  store, not in `.env`.
- Start agents at the **Observes** or **Recommends** tier and promote them
  only when you trust what they do. Mark your crown-jewel and OT assets as
  protected so no agent acts on them.
- Forward the audit trail to your SIEM.
- Leave OAuth on the MCP surface off unless you need it; see
  [mcp-oauth.md](docs/mcp-oauth.md).

On `start.sh`, desktop source mode and Compose, the database passwords, the
JWT secret and the Redis password live in owner-only files (`0600`, in a
`0700` directory) in `~/.correl8`. They are protected by file permissions,
**not encrypted at rest**: that user, root, and anything that reads the disk
can read them.

Related operator guides: [security keys](docs/security-keys.md),
[break-glass accounts](docs/break-glass.md),
[compromise recovery](docs/compromise-recovery.md),
[audit trail](docs/audit-trail.md).

## Contact

Security reports and questions: **info@correl8.co**
