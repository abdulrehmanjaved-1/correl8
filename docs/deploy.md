# Deploy on a server (Docker)

The quickest way to run Correl8 on a Linux VM or server: everything runs in
Docker, built from this repository with one script.

**You need:** Linux with Docker Engine and the Compose plugin, Git, about
20 GB free disk and 8 GB RAM, and outbound internet for the first build
(container registries and PyPI/npm).

## 1. Free the ports

Correl8 uses ports **6987** (console and API), **8080** (LLM gateway),
**5432** (PostgreSQL), **6379** (Redis) and **8081** (daemon). If another
stack on the machine uses them, stop it first. Correl8 runs as its own
Compose project (`correl8`: containers `c8-*`, volumes `correl8_*`), so it
never touches another stack's data.

```bash
docker ps --format '{{.Names}}\t{{.Ports}}'   # check what is running
```

## 2. Get the code and build

The first build takes 20-40 minutes, depending on the network.

```bash
git clone <this repository's URL> correl8
cd correl8
deploy/compose.sh build
```

## 3. Start

```bash
deploy/compose.sh up            # starts everything, prints container status
deploy/compose.sh setup-code    # prints the one-time setup code
```

Open **http://localhost:6987** (from another machine, use an SSH tunnel:
`ssh -L 6987:127.0.0.1:6987 user@server`). Enter the setup code and create
the admin account. No default password ships.

## 4. Configure, in the console

1. **Settings → AI models**: add a provider key (or a local model) and pick
   the model per agent. A stronger model for Chat and Investigation gives
   better-cited conclusions; triage can use a cheaper one.
2. **Settings → Budgets**: set a monthly spend cap.
3. **Settings → Integrations**: connect your SIEM (e.g. Splunk at
   `https://<splunk-host>:8089`; turn `verify_ssl` off only for a lab with a
   self-signed certificate) and any tools agents may use.
4. **Settings → Alert collection**: choose which sources agents start from.
5. **Settings → Limits & autonomy**: keep the autonomy tier low for a pilot.

## Everyday commands

```bash
deploy/compose.sh up      # start / apply changes
deploy/compose.sh stop    # stop; data volumes are kept
deploy/compose.sh logs    # follow the API log
git pull && deploy/compose.sh build && deploy/compose.sh up   # update
```

Secrets for the install are created once in `~/.correl8/` and reused.

## Optional: more models in the dropdown

Create `deploy/override.yml` (not tracked by Git), then run
`deploy/compose.sh up`:

```yaml
services:
  backend:    { environment: { OPENAI_EXTRA_MODELS: "gpt-5.6-terra,gpt-5.6-luna" } }
  llm-worker: { environment: { OPENAI_EXTRA_MODELS: "gpt-5.6-terra,gpt-5.6-luna" } }
```
