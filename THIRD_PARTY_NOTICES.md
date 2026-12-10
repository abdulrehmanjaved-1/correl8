# Third-party notices

Correl8 is distributed with, or installs at build time, the third-party
software below. Each component is the property of its respective authors and
is used under its own licence; the full licence texts ship with each package
(in its distribution metadata, `node_modules/<package>/LICENSE`, or the
container image). This list covers the main direct dependencies; transitive
dependencies are pinned in `requirements.lock`, `clients/web/package-lock.json`
and `services/agent/package-lock.json`.

## Python (backend, daemon, workers)

Versions as pinned in `requirements.lock`.

| Package | Version | Licence |
|---|---|---|
| fastapi | 0.165.0 | MIT |
| uvicorn | 0.54.0 | BSD-3-Clause |
| pydantic | 2.14.4 | MIT |
| pydantic-settings | 2.16.2 | MIT |
| sqlalchemy | 2.1.8 | MIT |
| alembic | 1.20.1 | MIT |
| psycopg2-binary | 2.9.13 | LGPL-3.0-or-later (with linking exceptions) |
| anthropic | 1.0.0 | MIT |
| openai | 3.3.1 | Apache-2.0 |
| mcp | 2.3.0 | MIT |
| httpx | 0.29.0 | BSD-3-Clause |
| requests | 2.34.2 | Apache-2.0 |
| urllib3 | 2.8.0 | MIT |
| aiohttp | 3.14.5 | Apache-2.0 |
| boto3 | 1.44.14 | Apache-2.0 |
| pyyaml | 6.0.4 | MIT |
| numpy | 2.5.5 | BSD-3-Clause |
| pyarrow | 26.0.0 | Apache-2.0 |
| ijson | 3.6.0 | BSD-3-Clause |
| python-multipart | 0.0.34 | Apache-2.0 |
| email-validator | 2.4.0 | Unlicense |
| liteparse | 2.21.0 | Apache-2.0 |
| sshtunnel | 0.5.1 | MIT |
| pysocks | 1.7.1 | BSD-3-Clause |
| socksio | 1.0.0 | MIT |
| uv | 0.13.10 | MIT OR Apache-2.0 |
| bcrypt | 5.1.0 | Apache-2.0 |
| pyjwt | 2.15.1 | MIT |
| pyotp | 2.12.4 | MIT |
| cryptography | 50.0.2 | Apache-2.0 OR BSD-3-Clause |
| webauthn | 3.0.1 | BSD-3-Clause |
| slowapi | 0.1.10 | MIT |
| itsdangerous | 2.2.0 | BSD-3-Clause |
| arq | 0.28.0 | MIT |
| redis | 5.3.1 | MIT |
| bullmq | 2.15.0 | MIT |
| aiokafka | 0.15.0 | Apache-2.0 |
| taxii2-client | 2.3.0 | BSD-3-Clause |
| sentry-sdk | 2.73.0 | MIT |
| prometheus-client | 0.26.0 | Apache-2.0 |
| opentelemetry-api | 1.45.2 | Apache-2.0 |
| opentelemetry-sdk | 1.45.2 | Apache-2.0 |
| opentelemetry-exporter-otlp-proto-grpc | 1.45.2 | Apache-2.0 |
| opentelemetry-exporter-otlp-proto-http | 1.45.2 | Apache-2.0 |
| opentelemetry-instrumentation-fastapi | 0.66b2 | Apache-2.0 |
| opentelemetry-instrumentation-sqlalchemy | 0.66b2 | Apache-2.0 |
| zxcvbn | 4.5.0 | MIT |
| fastapi-offline | 1.7.7 | MIT |

## Console (`clients/web`)

| Package | Version range | Licence |
|---|---|---|
| @tanstack/react-virtual | 3.14.32 | MIT |
| axios | ^1.22.0 | MIT |
| date-fns | ^4.4.0 | MIT |
| qrcode | ^1.5.4 | MIT |
| react | ^19.3.1 | MIT |
| react-dom | ^19.3.1 | MIT |
| react-markdown | ^10.1.0 | MIT |
| react-router-dom | ^7.18.7 | MIT |
| remark-breaks | ^4.0.0 | MIT |
| remark-gfm | ^4.0.1 | MIT |
| yaml | ^2.9.1 | ISC |

## Agent layer (`services/agent`)

| Package | Version range | Licence |
|---|---|---|
| @opentelemetry/api | ^1.10.0 | Apache-2.0 |
| @opentelemetry/context-async-hooks | ^3.1.2 | Apache-2.0 |
| @opentelemetry/core | ^3.1.2 | Apache-2.0 |
| @opentelemetry/exporter-trace-otlp-grpc | ^0.302.0 | Apache-2.0 |
| @opentelemetry/resources | ^3.0.0 | Apache-2.0 |
| @opentelemetry/sdk-trace | ^3.0.0 | Apache-2.0 |
| ajv | ^8.20.0 | MIT |
| bullmq | 5.81.3 | MIT |
| openai | ^7.69.0 | Apache-2.0 |
| p-limit | ^7.3.3 | MIT |
| pg | ^8.23.1 | MIT |
| yaml | ^2.9.1 | ISC |

## Container images used at runtime

| Image | Licence |
|---|---|
| PostgreSQL 16 | PostgreSQL License |
| Redis 7 | BSD-3-Clause (up to 7.2); RSALv2 / SSPLv1 (7.4 and later) |
| Bifrost LLM gateway | Apache-2.0 |
| Python and Node.js base images | PSF-2.0 / MIT, plus the licences of the Debian or Alpine packages they contain |

Optional profiles (Grafana, Prometheus, OpenTelemetry Collector, Kafka, Elastic,
Splunk, MISP, Wazuh) pull their vendors' published images, each under its
vendor's own licence and terms.

## Vendor marks

Vendor logos under `docs/design/console/assets/logos/vendors/` are trademarks
of their owners and are used only to identify integrations; sources and terms
are listed in that folder's README.
