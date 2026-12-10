{{/*
Shared `env:` and `envFrom:` block for backend/daemon/llm-worker pods.

Usage (inside a container spec):
  envFrom:
    {{- include "correl8.envFrom" . | nindent 12 }}
  env:
    {{- include "correl8.env" . | nindent 12 }}

Both helpers take the root context directly. They pull the generated ConfigMap
and Secret, plus the discrete POSTGRES_* connection parts and REDIS_URL (which
have to be assembled at render time because they embed service DNS + a secret
reference). The app builds and URL-encodes the DSN from POSTGRES_* itself, so
passwords with special characters survive intact (no pre-built DATABASE_URL).

NOTE: secret.yaml is only rendered when secrets.existingSecret is empty AND
secrets.externalSecret.enabled is false. Either way the secretRef below points
at a Secret of the same name (user-supplied, ESO-materialized, or
chart-templated).
*/}}
{{- define "correl8.envFrom" -}}
- configMapRef:
    name: {{ include "correl8.configmap.fullname" . }}
- secretRef:
    name: {{ include "correl8.secret.fullname" . }}
{{- end -}}

{{/*
State Directory. CORREL8_DIR is deliberately NOT in correl8.env: it must only be set
where the volume is actually mounted, or a workload advertises a path it cannot
write. Include all three together, or none.

CORREL8_ERASURE_DIR is set only off an emptyDir: the erasure list must outlive a
pod, or a restore would bring an erased person's data back. The apply upgrade
Job mounts the volume and sets it too (templates/upgrade.yaml).
*/}}
{{- define "correl8.stateEnv" -}}
- name: CORREL8_DIR
  value: {{ .Values.stateDirectory.mountPath | quote }}
{{- /* A per-pod emptyDir cannot hold a credential: Settings refuses to save one. */}}
{{- if hasKey .Values.stateDirectory.volume "emptyDir" }}
- name: CORREL8_DIR_EPHEMERAL
  value: "true"
{{- else }}
- name: CORREL8_ERASURE_DIR
  value: {{ .Values.stateDirectory.mountPath | quote }}
{{- end }}
{{- end -}}

{{- define "correl8.stateVolumeMount" -}}
- name: correl8-state
  mountPath: {{ .Values.stateDirectory.mountPath }}
{{- end -}}

{{- define "correl8.stateVolume" -}}
- name: correl8-state
  {{- toYaml .Values.stateDirectory.volume | nindent 2 }}
{{- end -}}

{{/*
Operator-supplied CA PEM for TLS-inspecting proxies. Include all three together
(or none) on backend, daemon, llm-worker, agent-worker, and agent-serve only —
the same rule as correl8.state*: env without the mount advertises a path the
container cannot read. Empty existingSecret and existingConfigMap skip every
helper. Prefer the Secret when both are set.
*/}}
{{- define "correl8.caBundleEnv" -}}
{{- if or .Values.caBundle.existingSecret .Values.caBundle.existingConfigMap }}
- name: SSL_CERT_FILE
  value: {{ .Values.caBundle.mountPath | quote }}
- name: REQUESTS_CA_BUNDLE
  value: {{ .Values.caBundle.mountPath | quote }}
- name: NODE_EXTRA_CA_CERTS
  value: {{ .Values.caBundle.mountPath | quote }}
{{- end }}
{{- end -}}

{{- define "correl8.caBundleVolumeMount" -}}
{{- if or .Values.caBundle.existingSecret .Values.caBundle.existingConfigMap }}
- name: correl8-ca-bundle
  mountPath: {{ .Values.caBundle.mountPath }}
  subPath: ca-bundle.pem
  readOnly: true
{{- end }}
{{- end -}}

{{- define "correl8.caBundleVolume" -}}
{{- if .Values.caBundle.existingSecret }}
- name: correl8-ca-bundle
  secret:
    secretName: {{ .Values.caBundle.existingSecret | quote }}
    items:
      - key: {{ .Values.caBundle.key | default "ca.crt" | quote }}
        path: ca-bundle.pem
{{- else if .Values.caBundle.existingConfigMap }}
- name: correl8-ca-bundle
  configMap:
    name: {{ .Values.caBundle.existingConfigMap | quote }}
    items:
      - key: {{ .Values.caBundle.key | default "ca.crt" | quote }}
        path: ca-bundle.pem
{{- end }}
{{- end -}}

{{- define "correl8.env" -}}
- name: HOME
  value: "/home/correl8"
{{- if .Values.bifrost.enabled }}
{{ include "correl8.bifrost.auth.env" . }}
{{- end }}
- name: POSTGRES_HOST
  value: {{ include "correl8.postgres.host" . | quote }}
- name: POSTGRES_PORT
  value: {{ include "correl8.postgres.port" . | toString | quote }}
- name: POSTGRES_DB
  value: {{ include "correl8.postgres.database" . | quote }}
{{/* Runtime login. The password mounted beside this is correl8_app's, not the owner's. */}}
- name: POSTGRES_USER
  value: "correl8_app"
{{- if .Values.redis.bitnami.enabled }}
{{- if .Values.redis.bitnami.auth.enabled }}
- name: REDIS_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "correl8.redis.bitnami.passwordSecret" . }}
      key: {{ include "correl8.redis.bitnami.passwordSecretKey" . }}
{{- end }}
- name: REDIS_URL
  value: {{ include "correl8.redis.url" . | quote }}
{{- else if .Values.redis.enabled }}
{{- /* An external URL given beside redis.enabled carries its own password, and REDIS_PASSWORD would replace it. */}}
{{- if not .Values.redis.external.url }}
{{- include "correl8.redis.auth.env" . | nindent 0 }}
{{- end }}
- name: REDIS_URL
  value: {{ include "correl8.redis.url" . | quote }}
{{- else if .Values.redis.external.url }}
- name: REDIS_URL
  value: {{ .Values.redis.external.url | quote }}
{{- else if .Values.redis.external.existingSecret }}
- name: REDIS_URL
  valueFrom:
    secretKeyRef:
      name: {{ .Values.redis.external.existingSecret }}
      key: {{ .Values.redis.external.existingSecretKey | default "REDIS_URL" }}
{{- end }}
{{- end -}}

{{/*
correl8.env for agent-serve and agent-worker: the same, but logging in as
correl8_agent, which holds only the agent tables (0081_agent_role), and without
Bifrost's admin password: the agent calls only /v1, and /api/* reconfigures the
gateway for every component.
*/}}
{{- define "correl8.agentEnv" -}}
{{- $env := include "correl8.env" . -}}
{{- $agent := replace "- name: POSTGRES_USER\n  value: \"correl8_app\"" "- name: POSTGRES_USER\n  value: \"correl8_agent\"" $env -}}
{{- if eq $env $agent }}{{ fail "correl8.env no longer sets POSTGRES_USER to correl8_app; update correl8.agentEnv" }}{{ end -}}
{{- if .Values.bifrost.enabled }}
{{- $auth := printf "\n%s" (include "correl8.bifrost.auth.env" .) -}}
{{- if not (contains $auth $agent) }}{{ fail "correl8.env no longer carries correl8.bifrost.auth.env; update correl8.agentEnv" }}{{ end -}}
{{- $agent = replace $auth "" $agent -}}
{{- end -}}
{{- $agent -}}
{{- end -}}

{{/*
The agent pods' database password. POSTGRES_PASSWORD is correl8_agent's, read
from the app Secret by name. These pods do not load that Secret whole.
*/}}
{{- define "correl8.agentPostgresEnv" -}}
- name: POSTGRES_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "correl8.postgres.appPasswordSecret" . }}
      key: {{ include "correl8.postgres.agentPasswordSecretKey" . }}
{{- end -}}

{{/*
The other app-Secret keys the agent layer reads. Each ref is optional: a
missing key leaves the variable unset, and the chart's defaults render none of
the three. An empty string is not the same — the harness sends BIFROST_API_KEY
as given and substitutes a placeholder only when the variable is absent.
extraEnv is the caller's list; a name it already sets is left to that entry.
*/}}
{{- define "correl8.agentSecretEnv" -}}
{{- $ctx := .context -}}
{{- $names := list -}}
{{- range .extraEnv | default list }}
{{- if and (kindIs "map" .) (kindIs "string" .name) }}
{{- $names = append $names .name -}}
{{- end }}
{{- end }}
{{- $secret := include "correl8.secret.fullname" $ctx -}}
{{- range $key := list "AGENT_INTERNAL_TOKEN" "AGENT_INTERNAL_TOKEN_PREVIOUS" "BIFROST_API_KEY" }}
{{- if not (has $key $names) }}- name: {{ $key }}
  valueFrom:
    secretKeyRef:
      name: {{ $secret }}
      key: {{ $key }}
      optional: true
{{ end }}{{/* The newline above stays: trimming this end glues the next entry on. */}}
{{- end }}
{{- end -}}

{{/*
Discrete Redis parts for the agent pods, for the reason correl8.env ships discrete
POSTGRES_*: the kubelet substitutes $(REDIS_PASSWORD) into a URL unencoded, so one
holding @ / : or # misparses. Only the agent reads these, and only when REDIS_HOST
is set (services/agent/core/db.ts::redisConfig). Nothing is emitted for an external
Redis given as a URL — there are no parts to name.
*/}}
{{- define "correl8.agentRedisEnv" -}}
{{- if .Values.redis.bitnami.enabled }}
- name: REDIS_HOST
  value: {{ .Values.redis.bitnami.fullnameOverride | default (printf "%s-redis-master" .Release.Name) | quote }}
- name: REDIS_PORT
  value: "6379"
- name: REDIS_DB
  value: {{ include "correl8.redis.database" . | quote }}
{{- else if .Values.redis.enabled }}
- name: REDIS_HOST
  value: {{ include "correl8.redis.fullname" . | quote }}
- name: REDIS_PORT
  value: {{ .Values.redis.service.port | default 6379 | toString | quote }}
- name: REDIS_DB
  value: {{ include "correl8.redis.database" . | quote }}
{{- end }}
{{- end -}}
