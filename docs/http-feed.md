# HTTP feed contract, version 1

A detection service joins Correl8 by serving this contract over HTTPS. Correl8
polls it like any built-in alert source: it keeps the cursor, records
Integration Health, and applies the source's interval, severity floor and cap
from the Federation page. Correl8 needs no code for the service.

Set it up in Settings → Integrations → Add integration → **HTTP Feed**: the
feed URL, a bearer token and a page size. Each further feed is another
instance of HTTP Feed (Configure → Add another), with a label of its own.

Inside version 1, changes are additive only. A field Correl8 does not know is
ignored.

## Request

```
GET <url>?cursor=<cursor>&limit=<n>
Authorization: Bearer <token>
Accept: application/json
Correl8-Feed-Contract: 1
```

- `limit` is the page size, at most 500. Return at most that many findings.
- The URL must be `https`. It may be on a private or loopback address (a feed
  beside Correl8); the cloud metadata address is refused. A query string saved
  in the URL is dropped.
- Correl8 does not follow redirects: a 3xx is a failed fetch.
- A response body over 10 MB is refused.
- The certificate is checked against Correl8's trust store. A feed signed by a
  private CA needs that CA in the deployment's bundle (`SSL_CERT_FILE`, see
  `env.example`).
- Through a proxy: the proxy block on the HTTP Feed integration serves every
  feed.

## Response

```json
{
  "contract": 1,
  "findings": [ ... ],
  "next_cursor": "<opaque>",
  "has_more": false
}
```

- `contract` must be `1`. Any other value, or a body that is not JSON, fails
  the fetch and stores nothing.
- `next_cursor` is an opaque, non-empty string of at most 1 KB. Correl8 stores
  it as-is and sends it back on the next request.
- `has_more: true` asks Correl8 to fetch the next page now. Correl8 keeps paging
  until `has_more` is false, a page is empty, or the source's cap is reached.
- Order findings oldest first.

## The cursor

- **First fetch.** With no stored cursor Correl8 sends `cursor=latest`. Answer
  with no findings and a cursor at your newest point. Correl8 never backfills;
  findings sent on this request are ignored.
- **After a failure** (any HTTP error, a timeout, a refused response) the
  stored cursor does not move, and the next poll asks again from it. So does
  a stop before the page is stored. Serve the same findings again for the same
  cursor; Correl8 drops the ones it already holds.
- Two instances keep separate cursors.

## A finding

| Field | Type | |
|---|---|---|
| `id` | string, at most 200 characters | **Required.** Your own id. It is the finding's external id; Correl8 builds the finding id from it. |
| `timestamp` | ISO 8601 string | **Required.** When the detection happened. |
| `title` | string | Cut to 200 characters. |
| `description` | string | Cut to 500 characters. |
| `severity` | `low`, `medium`, `high` or `critical` | Optional; see below. |
| `anomaly_score` | number, 0 to 1 | |
| `mitre_predictions` | `{"T1071.001": 0.8}` or `["T1071.001"]` | Technique ids, with a confidence or `null`. |
| `entity_context` | object | Hosts, IPs, users and so on, as Correl8's findings carry them. |
| `evidence_links` | array | |
| `source_evidence` | object | The raw records behind the finding; see below. |

A finding that is missing `id` or `timestamp`, or has a field of the wrong
type or out of range, is skipped and counted as dropped on Integration Health.
One bad finding never fails the page.

Correl8 sets these itself and ignores them in the payload:

- `finding_id` is `feed-<id>` (an instance: `feed-<label>-<id>`), hashed when
  it would not fit. On the base feed an id that starts like an instance label
  and a hyphen (`det-7`) becomes `feed-_det-7`, so it can never equal an
  instance's id.
- `data_source` is the integration id: `http-feed`, or the instance's
  `http-feed-<label>`. This is the name findings are shown under.
- `entity_context.netflow_digest` is computed by Correl8 from the records.

So a feed cannot reuse another source's ids or suppress its findings.

**Severity and the floor.** Severity is optional, and a finding without one is
stored with none. A severity floor set on the source in Federation drops every
finding without a severity, so leave the floor unset for a feed that does not
grade its findings.

Finding text is remote text that reaches Correl8's agents. Correl8 caps it as it
caps alert text from other sources; do not put instructions in it.

## Source evidence

```json
"source_evidence": {
  "telemetry_kind": "netflow",
  "schema_id": "detector.netflow.v1",
  "records": [ ... ],
  "total_records": 2400
}
```

- `telemetry_kind` is `netflow`, `dns`, `http_session` or `generic_log`.
- `records` keeps at most 100; more are cut to 100 and the evidence is marked
  truncated. `total_records` is the full count, which may be higher.
- `status` is optional and defaults to `available`.
- Evidence that does not validate is stored with status `invalid`. The
  finding is still stored.
- For `netflow`, use the field names Correl8's flow digest reads:
  `source_ip`, `destination_ip`, `destination_port`, `protocol`, `timestamp`,
  `forward_bytes`, `backward_bytes`, `forward_packets`, `backward_packets`.
  Correl8 computes the digest over every record sent and, when the finding has
  no `title` or `description`, writes them from the digest.

Evidence copies your data into Correl8's database. Deleting it at your end does
not delete Correl8's copy.

## Errors

Integration Health names why a fetch failed:

| What happened | Shown as |
|---|---|
| 401 or 403 | auth |
| Timeout, refused connection, DNS failure | network |
| 429 | quota |
| 5xx, another contract version, not JSON, a body over 10 MB, a bad `next_cursor` | upstream |
| No URL or token saved, a refused URL, a redirect | config |

## Worked example

First poll of a new feed:

```
GET /correl8/findings?cursor=latest&limit=100
→ {"contract": 1, "findings": [], "next_cursor": "4120", "has_more": false}
```

A later poll:

```
GET /correl8/findings?cursor=4120&limit=100
→ {
  "contract": 1,
  "findings": [
    {
      "id": "det-4120",
      "timestamp": "2026-12-03T10:15:02Z",
      "title": "Beaconing from 10.0.4.17",
      "severity": "high",
      "anomaly_score": 0.91,
      "mitre_predictions": {"T1071.001": 0.8},
      "entity_context": {"src_ips": ["10.0.4.17"], "dst_ips": ["203.0.113.50"]}
    },
    {
      "id": "det-4121",
      "timestamp": "2026-12-03T10:15:40Z",
      "source_evidence": {
        "telemetry_kind": "netflow",
        "schema_id": "detector.netflow.v1",
        "total_records": 1,
        "records": [{
          "source_ip": "10.0.4.17", "destination_ip": "203.0.113.50",
          "destination_port": 443, "protocol": "TCP",
          "timestamp": "2026-12-03T10:15:38Z",
          "forward_bytes": 1200, "backward_bytes": 64000,
          "forward_packets": 12, "backward_packets": 48
        }]
      }
    }
  ],
  "next_cursor": "4122",
  "has_more": false
}
```

The second finding has no title, so Correl8 titles it
`10.0.4.17 → 203.0.113.50:443` from its flows.

## Reference feed

`tests/http_feed/reference_feed.py` implements this contract with the
standard library, for trying a setup end to end:

```
python -m tests.http_feed.reference_feed --cert cert.pem --key key.pem \
    --port 8443 --token secret
curl -k -X POST 'https://localhost:8443/emit?n=3&kind=plain'
```
