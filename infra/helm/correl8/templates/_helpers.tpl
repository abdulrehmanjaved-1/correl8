{{/*
Expand the name of the chart.
*/}}
{{- define "correl8.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a fully qualified app name.
*/}}
{{- define "correl8.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Chart label (chart+version).
*/}}
{{- define "correl8.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels.
*/}}
{{- define "correl8.labels" -}}
helm.sh/chart: {{ include "correl8.chart" . }}
{{ include "correl8.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: correl8
{{- with .Values.commonLabels }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{/*
Selector labels.
*/}}
{{- define "correl8.selectorLabels" -}}
app.kubernetes.io/name: {{ include "correl8.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Per-component names and labels.
*/}}
{{- define "correl8.backend.fullname" -}}
{{- printf "%s-backend" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.daemon.fullname" -}}
{{- printf "%s-daemon" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.llmWorker.fullname" -}}
{{- printf "%s-llm-worker" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.agentWorker.fullname" -}}
{{- printf "%s-agent-worker" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.agentServe.fullname" -}}
{{- printf "%s-agent-serve" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.agentShell.fullname" -}}
{{- printf "%s-agent-shell" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.mcpRunner.fullname" -}}
{{- printf "%s-mcp-runner" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Secret holding MCP_RUNNER_TOKEN: the operator's when secrets.existingSecret or
externalSecret supplies one (it must carry that key), else the chart's own.
Never the app Secret the chart templates itself.
*/}}
{{- define "correl8.mcpRunner.tokenSecret" -}}
{{- if or .Values.secrets.existingSecret .Values.secrets.externalSecret.enabled -}}
{{- include "correl8.secret.fullname" . -}}
{{- else -}}
{{- include "correl8.mcpRunner.fullname" . -}}
{{- end -}}
{{- end -}}

{{/*
Secret holding SHELL_TOKEN, chosen as correl8.mcpRunner.tokenSecret chooses.
*/}}
{{- define "correl8.agentShell.tokenSecret" -}}
{{- if or .Values.secrets.existingSecret .Values.secrets.externalSecret.enabled -}}
{{- include "correl8.secret.fullname" . -}}
{{- else -}}
{{- include "correl8.agentShell.fullname" . -}}
{{- end -}}
{{- end -}}

{{/*
MCP_RUNNER_URL and MCP_RUNNER_TOKEN for the backend and daemon; nothing when the
runner is off. The token ref is optional so an existingSecret without the key
leaves only the runner unready, not the app (the runner's own ref is required).
*/}}
{{- define "correl8.mcpRunnerEnv" -}}
{{- if .Values.mcpRunner.enabled }}
- name: MCP_RUNNER_URL
  value: {{ printf "http://%s:6991" (include "correl8.mcpRunner.fullname" .) | quote }}
- name: MCP_RUNNER_TOKEN
  valueFrom:
    secretKeyRef:
      name: {{ include "correl8.mcpRunner.tokenSecret" . }}
      key: MCP_RUNNER_TOKEN
      optional: true
{{- end }}
{{- end -}}

{{/*
Detection rule repositories: read-write on the backend, which clones into them,
read-only on the runner. Nothing when detectionRules.volume is unset.
*/}}
{{- define "correl8.detectionRulesVolumeMount" -}}
{{- if .context.Values.detectionRules.volume }}
- name: detection-rules
  mountPath: /home/correl8/security-detections
  {{- if .readOnly }}
  readOnly: true
  {{- end }}
{{- end }}
{{- end -}}

{{- define "correl8.detectionRulesVolume" -}}
{{- with .Values.detectionRules.volume }}
- name: detection-rules
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end -}}

{{- define "correl8.postgres.fullname" -}}
{{- printf "%s-postgres" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.redis.fullname" -}}
{{- printf "%s-redis" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.bifrost.fullname" -}}
{{- printf "%s-bifrost" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.configmap.fullname" -}}
{{- printf "%s-config" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.secret.fullname" -}}
{{- if .Values.secrets.existingSecret -}}
{{- .Values.secrets.existingSecret -}}
{{- else -}}
{{- printf "%s-secrets" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Owner password only. Not the app Secret: that one is envFrom'd into the
backend, the daemon and llm-worker, and the owner password must not ride along.
*/}}
{{- define "correl8.postgres.ownerSecret" -}}
{{- printf "%s-postgres" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "correl8.postgres.usesChartOwnerSecret" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- else if or .Values.secrets.existingSecret .Values.secrets.externalSecret.enabled -}}
{{- else if and .Values.postgresql.enabled .Values.postgresql.auth.existingSecret -}}
{{- else if and (not .Values.postgresql.enabled) .Values.postgresql.external.existingSecret -}}
{{- else -}}
true
{{- end -}}
{{- end -}}

{{/*
Per-component selector labels. Usage:
  {{- include "correl8.componentSelectorLabels" (dict "context" . "component" "backend") | nindent 4 }}
*/}}
{{- define "correl8.componentSelectorLabels" -}}
{{- $ctx := .context -}}
{{ include "correl8.selectorLabels" $ctx }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{/*
Per-component labels (selector + common).
*/}}
{{- define "correl8.componentLabels" -}}
{{- $ctx := .context -}}
{{ include "correl8.labels" $ctx }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{/*
Service account name.
*/}}
{{- define "correl8.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "correl8.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{/*
Resolve an image reference. Every image the chart renders goes through here, so
global.imageRegistry moves all of them.
Usage:
  Correl8's own:  include "correl8.image" (dict "context" . "component" "backend")
  Third-party:  include "correl8.image" (dict "context" . "component" "postgresql" "default" "library/postgres")
  Nested image: add "image" <dict> (and "suffix" for a Correl8 image), e.g. Medic's gateway.
Correl8's own: an empty repository derives <registry>/<imageNamespace>-<suffix>,
the registry falling back to ghcr.io. Third-party: the chart's default
repository ("default") moves to <registry>/<path> when global.imageRegistry is
set, with any registry host stripped and Docker Hub's implied library/ written
out; unset, it renders unchanged. A repository an operator sets is verbatim.
A Correl8 image's tag defaults to the appVersion; a set digest replaces the tag. The pinned
third-party tags carry their digest ("16-alpine@sha256:..."), so an operator's
tag replaces the pin. The "llmWorker" component reuses the backend image.
*/}}
{{- define "correl8.image" -}}
{{- $ctx := .context -}}
{{- $comp := .component -}}
{{- $img := .image | default (get (get $ctx.Values $comp | default dict) "image") | default dict -}}
{{- $repo := $img.repository | default "" -}}
{{- $tag := $img.tag | default "" | toString -}}
{{- $digest := $img.digest | default "" -}}
{{- $registry := $ctx.Values.global.imageRegistry | default "" -}}
{{- /* llm-worker reuses the backend image when not set explicitly */ -}}
{{- if and (eq $comp "llmWorker") (eq $repo "") -}}
  {{- $backendImg := $ctx.Values.backend.image | default dict -}}
  {{- $repo = $backendImg.repository | default "" -}}
  {{- if eq $tag "" -}}{{- $tag = $backendImg.tag | default "" | toString -}}{{- end -}}
  {{- $digest = $digest | default $backendImg.digest | default "" -}}
{{- end -}}
{{- if .default -}}
  {{- if and $registry (or (eq $repo "") (eq $repo .default)) -}}
    {{- $parts := splitList "/" .default -}}
    {{- $host := first $parts -}}
    {{- if and (gt (len $parts) 1) (or (contains "." $host) (contains ":" $host) (eq $host "localhost")) -}}
      {{- $parts = rest $parts -}}
    {{- end -}}
    {{- if eq (len $parts) 1 -}}{{- $parts = prepend $parts "library" -}}{{- end -}}
    {{- $repo = printf "%s/%s" $registry (join "/" $parts) -}}
  {{- else if eq $repo "" -}}
    {{- $repo = .default -}}
  {{- end -}}
{{- else if eq $repo "" -}}
  {{- /* Map the chart component names to image suffixes. The agent layer is
         Node, not Python: agentWorker/agentServe share the agent image and
         differ only in their command (infra/docker/Dockerfile.agent). */ -}}
  {{- $suffixes := dict "daemon" "daemon" "agentWorker" "agent" "agentServe" "agent" "mcpRunner" "mcp-runner" -}}
  {{- $suffix := .suffix | default (get $suffixes $comp) | default "backend" -}}
  {{- $repo = printf "%s/%s-%s" ($registry | default "ghcr.io") $ctx.Values.global.imageNamespace $suffix -}}
{{- end -}}
{{- if and (eq $tag "") (not .default) -}}{{- $tag = $ctx.Chart.AppVersion | toString -}}{{- end -}}
{{- if $digest -}}
  {{- printf "%s@%s" $repo $digest -}}
{{- else if $tag -}}
  {{- printf "%s:%s" $repo $tag -}}
{{- else -}}
  {{- $repo -}}
{{- end -}}
{{- end -}}

{{/*
Resolve image pull policy for a component (or a passed "image"), inheriting from global.
*/}}
{{- define "correl8.imagePullPolicy" -}}
{{- $ctx := .context -}}
{{- $img := .image | default (get (get $ctx.Values .component | default dict) "image") | default dict -}}
{{- $img.pullPolicy | default $ctx.Values.global.imagePullPolicy | default "IfNotPresent" -}}
{{- end -}}

{{/*
Image pull secrets list.
*/}}
{{- define "correl8.imagePullSecrets" -}}
{{- with .Values.global.imagePullSecrets }}
imagePullSecrets:
{{- toYaml . | nindent 2 }}
{{- end }}
{{- end -}}

{{/*
Postgres host/port/database resolution. Three modes:
  1. MVP in-chart StatefulSet (postgresql.enabled=true, bitnami.enabled=false)
  2. Bitnami postgresql subchart (postgresql.bitnami.enabled=true)
  3. External DB (postgresql.enabled=false)
*/}}
{{- define "correl8.postgres.host" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- .Values.postgresql.bitnami.fullnameOverride | default (printf "%s-postgresql" .Release.Name) -}}
{{- else if .Values.postgresql.enabled -}}
{{ include "correl8.postgres.fullname" . }}
{{- else -}}
{{- required "postgresql.external.host is required when postgresql.enabled=false and postgresql.bitnami.enabled=false" .Values.postgresql.external.host -}}
{{- end -}}
{{- end -}}

{{- define "correl8.postgres.port" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- .Values.postgresql.bitnami.primary.service.ports.postgresql | default 5432 -}}
{{- else if .Values.postgresql.enabled -}}
{{- .Values.postgresql.service.port | default 5432 -}}
{{- else -}}
{{- .Values.postgresql.external.port | default 5432 -}}
{{- end -}}
{{- end -}}

{{- define "correl8.postgres.database" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- .Values.postgresql.bitnami.auth.database | default "c8_soc" -}}
{{- else if .Values.postgresql.enabled -}}
{{- .Values.postgresql.auth.database | default "c8_soc" -}}
{{- else -}}
{{- .Values.postgresql.external.database | default "c8_soc" -}}
{{- end -}}
{{- end -}}

{{- define "correl8.postgres.username" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- .Values.postgresql.bitnami.auth.username | default "c8" -}}
{{- else if .Values.postgresql.enabled -}}
{{- .Values.postgresql.auth.username | default "c8" -}}
{{- else -}}
{{- .Values.postgresql.external.username | default "c8" -}}
{{- end -}}
{{- end -}}

{{/*
Name of the secret holding the database owner password. The database server
and the upgrade Jobs read it. App workloads do not. Bitnami emits its own
secret (<release>-postgresql) with key `password`.
*/}}
{{- define "correl8.postgres.passwordSecret" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- if .Values.postgresql.bitnami.auth.existingSecret -}}
{{- .Values.postgresql.bitnami.auth.existingSecret -}}
{{- else -}}
{{- .Values.postgresql.bitnami.fullnameOverride | default (printf "%s-postgresql" .Release.Name) -}}
{{- end -}}
{{- else if .Values.postgresql.enabled -}}
{{- if .Values.postgresql.auth.existingSecret -}}
{{- .Values.postgresql.auth.existingSecret -}}
{{- else if or .Values.secrets.existingSecret .Values.secrets.externalSecret.enabled -}}
{{- include "correl8.secret.fullname" . -}}
{{- else -}}
{{- include "correl8.postgres.ownerSecret" . -}}
{{- end -}}
{{- else -}}
{{- if .Values.postgresql.external.existingSecret -}}
{{- .Values.postgresql.external.existingSecret -}}
{{- else if or .Values.secrets.existingSecret .Values.secrets.externalSecret.enabled -}}
{{- include "correl8.secret.fullname" . -}}
{{- else -}}
{{- include "correl8.postgres.ownerSecret" . -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "correl8.postgres.passwordSecretKey" -}}
{{- if .Values.postgresql.bitnami.enabled -}}
{{- /* Bitnami postgresql secret key is "password" for the non-superuser. */ -}}
{{- .Values.postgresql.bitnami.auth.secretKeys.userPasswordKey | default "password" -}}
{{- else if .Values.postgresql.enabled -}}
{{- .Values.postgresql.auth.existingSecretKey | default "POSTGRES_PASSWORD" -}}
{{- else -}}
{{- .Values.postgresql.external.existingSecretKey | default "POSTGRES_PASSWORD" -}}
{{- end -}}
{{- end -}}

{{/*
correl8_app's password. App workloads receive this value as POSTGRES_PASSWORD.
The owner password (correl8.postgres.passwordSecret) stays on the database
server and the upgrade Jobs. Same Secret as the chart's other keys, including
when the operator brings their own: that Secret must also hold this key.
*/}}
{{- define "correl8.postgres.appPasswordSecret" -}}
{{- if .Values.secrets.existingSecret -}}
{{- .Values.secrets.existingSecret -}}
{{- else -}}
{{- include "correl8.secret.fullname" . -}}
{{- end -}}
{{- end -}}

{{- define "correl8.postgres.appPasswordSecretKey" -}}
POSTGRES_APP_PASSWORD
{{- end -}}

{{/* correl8_agent's password, in the same Secret. Only the agent pods and the upgrade Job get it. */}}
{{- define "correl8.postgres.agentPasswordSecretKey" -}}
POSTGRES_AGENT_PASSWORD
{{- end -}}

{{/*
REDIS_URL resolution. Same three modes as Postgres.

Bitnami redis defaults to password auth on — we pull the password from the
subchart's emitted secret at runtime via env-var substitution, so the URL
template here uses the $(REDIS_PASSWORD) placeholder which Kubernetes
expands from envFrom/env.
*/}}
{{- define "correl8.redis.url" -}}
{{- $db := include "correl8.redis.database" . -}}
{{- if .Values.redis.bitnami.enabled -}}
{{- $host := .Values.redis.bitnami.fullnameOverride | default (printf "%s-redis-master" .Release.Name) -}}
{{- $port := 6379 -}}
{{- if .Values.redis.bitnami.auth.enabled -}}
{{- printf "redis://:$(REDIS_PASSWORD)@%s:%v/%s" $host $port $db -}}
{{- else -}}
{{- printf "redis://%s:%v/%s" $host $port $db -}}
{{- end -}}
{{- else if .Values.redis.external.url -}}
{{- .Values.redis.external.url -}}
{{- else if .Values.redis.enabled -}}
{{- printf "redis://%s:%v/%s" (include "correl8.redis.fullname" .) (.Values.redis.service.port | default 6379) $db -}}
{{- else -}}
{{- required "redis.external.url is required when redis.enabled=false and redis.bitnami.enabled=false" "" -}}
{{- end -}}
{{- end -}}

{{/*
One definition because three have to agree: the URL above, the agent pods' REDIS_DB
and the KEDA scaler's databaseIndex — a scaler counting a different database reads
an empty queue. Does not govern redis.external.url, whose database that URL names.
*/}}
{{- define "correl8.redis.database" -}}
0
{{- end -}}

{{/*
Bitnami Redis password secret — used by app pods to resolve REDIS_PASSWORD.
*/}}
{{- define "correl8.redis.bitnami.passwordSecret" -}}
{{- if .Values.redis.bitnami.auth.existingSecret -}}
{{- .Values.redis.bitnami.auth.existingSecret -}}
{{- else -}}
{{- .Values.redis.bitnami.fullnameOverride | default (printf "%s-redis" .Release.Name) -}}
{{- end -}}
{{- end -}}

{{- define "correl8.redis.bitnami.passwordSecretKey" -}}
{{- .Values.redis.bitnami.auth.existingSecretPasswordKey | default "redis-password" -}}
{{- end -}}

{{/*
Password of the in-chart Redis. A Secret of its own (not the app Secret, and not
the redis.bitnami.auth keys), so the Redis pod holds only this. Name and key come
from redis.auth; redis.auth.existingSecret supplies a pre-created one and the
chart then renders none (templates/redis-secret.yaml).
*/}}
{{/* Non-empty when pods reach the chart's own Redis (not Bitnami, not an external URL). */}}
{{- define "correl8.redis.auth.inChart" -}}
{{- if and .Values.redis.enabled (not .Values.redis.bitnami.enabled) (not .Values.redis.external.url) -}}true{{- end -}}
{{- end -}}

{{- define "correl8.redis.auth.secretName" -}}
{{- .Values.redis.auth.existingSecret | default (printf "%s-auth" (include "correl8.redis.fullname" .)) -}}
{{- end -}}

{{- define "correl8.redis.auth.secretKey" -}}
{{- .Values.redis.auth.existingSecretKey | default "REDIS_PASSWORD" -}}
{{- end -}}

{{/*
The REDIS_PASSWORD env entry that reads it. Callers that talk to the in-chart
Redis include this; an external Redis URL carries its own password.
*/}}
{{- define "correl8.redis.auth.env" -}}
- name: REDIS_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "correl8.redis.auth.secretName" . }}
      key: {{ include "correl8.redis.auth.secretKey" . }}
{{- end -}}

{{/*
Is an external Redis URL stored in a secret?
*/}}
{{- define "correl8.redis.urlFromSecret" -}}
{{- if and .Values.redis.external.existingSecret (not .Values.redis.enabled) -}}
true
{{- end -}}
{{- end -}}

{{/*
NetworkPolicy ingress rule admitting networkPolicies.probeAllowFrom (node CIDRs)
to one httpGet probe port. Renders nothing when the list is empty.
Usage: include "correl8.networkPolicy.probeRule" (dict "context" . "port" 8080)
*/}}
{{- define "correl8.networkPolicy.probeRule" -}}
{{- with .context.Values.networkPolicies.probeAllowFrom -}}
- from:
    {{- range . }}
    - ipBlock:
        cidr: {{ . | quote }}
    {{- end }}
  ports:
    - protocol: TCP
      port: {{ $.port }}
{{- end }}
{{- end }}

{{/*
Admin password of the in-chart Bifrost. A Secret of its own (not the app Secret):
the Bifrost pod holds only this, and it stays whether or not secrets.existingSecret
or externalSecret replace the app Secret. bifrost.auth.existingSecret supplies a
pre-created one and the chart then renders none (templates/bifrost-secret.yaml).
*/}}
{{- define "correl8.bifrost.auth.secretName" -}}
{{- .Values.bifrost.auth.existingSecret | default (printf "%s-auth" (include "correl8.bifrost.fullname" .)) -}}
{{- end -}}

{{- define "correl8.bifrost.auth.secretKey" -}}
{{- .Values.bifrost.auth.existingSecretKey | default "BIFROST_ADMIN_PASSWORD" -}}
{{- end -}}

{{/* The BIFROST_ADMIN_PASSWORD env entry, for every pod that calls Bifrost's /api/*. */}}
{{- define "correl8.bifrost.auth.env" -}}
- name: BIFROST_ADMIN_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "correl8.bifrost.auth.secretName" . }}
      key: {{ include "correl8.bifrost.auth.secretKey" . }}
{{- end -}}

{{/*
Scheduled backups (backups.*). On only when a destination repository is named.
*/}}
{{- define "correl8.backups.enabled" -}}
{{- if .Values.backups.destination.repo -}}true{{- end -}}
{{- end -}}

{{- define "correl8.backups.fullname" -}}
{{- printf "%s-backup" (include "correl8.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* Not a local path: needs a network route out, so a rule with policies on. */}}
{{- define "correl8.backups.networkDestination" -}}
{{- if not (hasPrefix "/" .Values.backups.destination.repo) -}}true{{- end -}}
{{- end -}}

{{/*
backups.json as core/backup/schedule.py reads it: a one-element list. The two
optional counts are left out when unset, so their defaults stay in schedule.py.
Defined once: the release ConfigMap and the weight -20 hook copy both use it.
*/}}
{{- define "correl8.backups.json" -}}
{{- $d := .Values.backups.destination -}}
{{- $e := dict "name" ($d.name | default "default") "repo" $d.repo "passphrase_secret" (required "backups.destination.passphraseSecret is required: the key in backups.existingSecret that holds the repository passphrase" $d.passphraseSecret) "default" true -}}
{{- if $d.env }}{{- $_ := set $e "env" $d.env }}{{- end -}}
{{- if $d.intervalHours }}{{- $_ := set $e "interval_hours" (int $d.intervalHours) }}{{- end -}}
{{- if $d.keepLast }}{{- $_ := set $e "keep_last" (int $d.keepLast) }}{{- end -}}
{{- list $e | toJson -}}
{{- end -}}
