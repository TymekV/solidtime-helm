{{/*
Expand the name of the chart.
*/}}
{{- define "solidtime.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "solidtime.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "solidtime.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "solidtime.labels" -}}
helm.sh/chart: {{ include "solidtime.chart" . }}
{{ include "solidtime.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Component labels.
Usage: include "solidtime.component.labels" (dict "root" $ "component" "app")
*/}}
{{- define "solidtime.component.labels" -}}
{{ include "solidtime.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{/*
Component selector labels.
Usage: include "solidtime.component.selectorLabels" (dict "root" $ "component" "app")
*/}}
{{- define "solidtime.component.selectorLabels" -}}
{{ include "solidtime.selectorLabels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "solidtime.selectorLabels" -}}
app.kubernetes.io/name: {{ include "solidtime.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Env entry for a setting that can be supplied inline or read from an existing
Secret. A setting is either a plain value (inline) or a map:

  region: eu-central-1                                # inline shorthand
  region:                                             # or from a Secret
    secretKeyRef:
      name: my-s3-credentials
      key: region

Inline values are rendered elsewhere (ConfigMap or the chart's own Secret);
this helper only emits the `valueFrom` entry, and nothing when no reference is
configured.

Usage:
  include "solidtime.secretEnv" (dict
    "name" "S3_REGION"
    "path" "solidtime.config.filesystem.region"
    "pair" .Values.solidtime.config.filesystem.region
  )
*/}}
{{- define "solidtime.secretEnv" -}}
{{- $pair := .pair -}}
{{- if kindIs "map" $pair -}}
{{- $ref := $pair.secretKeyRef | default dict -}}
{{- if or (and $ref.name (not $ref.key)) (and $ref.key (not $ref.name)) -}}
{{- fail (printf "%s.secretKeyRef requires both `name` and `key`" .path) -}}
{{- end -}}
{{- if and $pair.value $ref.name -}}
{{- fail (printf "set only one of %s (inline) and %s.secretKeyRef" .path .path) -}}
{{- end -}}
{{- if and $ref.name $ref.key }}
- name: {{ .name }}
  valueFrom:
    secretKeyRef:
      name: {{ $ref.name }}
      key: {{ $ref.key }}
      {{- with $ref.optional }}
      optional: {{ . }}
      {{- end }}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Inline value of a setting, i.e. its plain value or its `value` field. Empty when
the setting is taken from a Secret instead.

Usage:
  include "solidtime.secretValue" (dict "pair" .Values.solidtime.config.filesystem.region)
*/}}
{{- define "solidtime.secretValue" -}}
{{- if kindIs "map" .pair -}}
{{- .pair.value | default "" -}}
{{- else -}}
{{- .pair | default "" -}}
{{- end -}}
{{- end }}

{{/*
Env entries for every value that may come from an existing Secret instead of the
values. The matching inline `value`s are rendered into the chart's own Secret,
which the workloads consume through `envFrom`.
*/}}
{{- define "solidtime.secretEnvRefs" -}}
{{- $config := .Values.solidtime.config -}}
{{- $filesystem := $config.filesystem | default dict -}}
{{- $sso := $config.sso | default dict -}}
{{- $oidc := $sso.oidc | default dict -}}
{{- $items := list -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "DB_URL" "path" "solidtime.config.database.url" "pair" $config.database.url)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_ACCESS_KEY_ID" "path" "solidtime.config.filesystem.accessKeyId" "pair" $filesystem.accessKeyId)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_SECRET_ACCESS_KEY" "path" "solidtime.config.filesystem.secretAccessKey" "pair" $filesystem.secretAccessKey)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_REGION" "path" "solidtime.config.filesystem.region" "pair" $filesystem.region)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_BUCKET" "path" "solidtime.config.filesystem.bucket" "pair" $filesystem.bucket)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_ENDPOINT" "path" "solidtime.config.filesystem.endpoint" "pair" $filesystem.endpoint)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_URL" "path" "solidtime.config.filesystem.url" "pair" $filesystem.url)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "SSO_OIDC_ISSUER" "path" "solidtime.config.sso.oidc.issuer" "pair" $oidc.issuer)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "SSO_OIDC_CLIENT_ID" "path" "solidtime.config.sso.oidc.clientId" "pair" $oidc.clientId)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "SSO_OIDC_CLIENT_SECRET" "path" "solidtime.config.sso.oidc.clientSecret" "pair" $oidc.clientSecret)) -}}
{{- join "" $items | trim -}}
{{- end }}
{{/*
True when the chart supplies the SSO role mappings file and therefore has to
mount it into the workloads that read it (app, queue, scheduler). The migration
Job is deliberately excluded: it needs no SSO configuration and must not depend
on the ConfigMap being created first.

Usage:
  include "solidtime.sso.roleMappings.mounts" $
*/}}
{{- define "solidtime.sso.roleMappings.mounts" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- $mappings := $oidc.roleMappings | default dict -}}
{{- if or $mappings.rules $mappings.existingConfigMap $mappings.existingSecret -}}
true
{{- end -}}
{{- end }}

{{/*
Volume that carries the SSO role mappings file. Inline rules are rendered into
a ConfigMap of the chart; an existing ConfigMap or Secret can be used instead.
*/}}
{{- define "solidtime.sso.roleMappings.volume" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- $mappings := $oidc.roleMappings | default dict -}}
{{- $key := $mappings.key | default "role-mappings.json" -}}
name: solidtime-sso-role-mappings
{{- if $mappings.existingSecret }}
secret:
  secretName: {{ $mappings.existingSecret | quote }}
  items:
    - key: {{ $key | quote }}
      path: role-mappings.json
{{- else if $mappings.existingConfigMap }}
configMap:
  name: {{ $mappings.existingConfigMap | quote }}
  items:
    - key: {{ $key | quote }}
      path: role-mappings.json
{{- else }}
configMap:
  name: {{ include "solidtime.fullname" . }}-sso-role-mappings
{{- end }}
{{- end }}

{{/*
Volume mount that places the SSO role mappings file at `mountPath`.
*/}}
{{- define "solidtime.sso.roleMappings.volumeMount" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- $mappings := $oidc.roleMappings | default dict -}}
name: solidtime-sso-role-mappings
mountPath: {{ $mappings.mountPath | default "/var/run/solidtime/sso/role-mappings.json" | quote }}
subPath: role-mappings.json
readOnly: true
{{- end }}

{{/*
Value of SSO_OIDC_ROLE_MAPPINGS_FILE. Points at the chart managed mount when one
is configured, otherwise at a path the user mounts themselves.
*/}}
{{- define "solidtime.sso.roleMappingsFile" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- $mappings := $oidc.roleMappings | default dict -}}
{{- if or $mappings.rules $mappings.existingConfigMap $mappings.existingSecret -}}
{{- $mappings.mountPath | default "/var/run/solidtime/sso/role-mappings.json" -}}
{{- else -}}
{{- $oidc.roleMappingsFile | default "" -}}
{{- end -}}
{{- end }}

{{/*
Value of SSO_ALLOW_HTTP_ENDPOINTS. An explicit value wins; otherwise it follows
the application default (true in `local` and `testing`, false everywhere else).
*/}}
{{- define "solidtime.sso.allowHttpEndpoints" -}}
{{- $config := .Values.solidtime.config -}}
{{- $sso := $config.sso | default dict -}}
{{- if kindIs "invalid" $sso.allowHttpEndpoints -}}
{{- if has ($config.env | default "production") (list "local" "testing") -}}
true
{{- else -}}
false
{{- end -}}
{{- else -}}
{{- $sso.allowHttpEndpoints -}}
{{- end -}}
{{- end }}

{{/*
Value of SSO_OIDC_ALLOWED_EMAIL_DOMAINS. A list in values is joined with commas;
a plain string is passed through. Empty means all domains are allowed.
*/}}
{{- define "solidtime.sso.allowedEmailDomains" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- if kindIs "slice" $oidc.allowedEmailDomains -}}
{{- join "," $oidc.allowedEmailDomains -}}
{{- else -}}
{{- $oidc.allowedEmailDomains | default "" -}}
{{- end -}}
{{- end }}

{{/*
Value of SSO_OIDC_ADDITIONAL_SCOPES. A list is rendered space separated (the
OAuth scope delimiter); a plain string is passed through.
*/}}
{{- define "solidtime.sso.additionalScopes" -}}
{{- $oidc := .Values.solidtime.config.sso.oidc | default dict -}}
{{- if kindIs "slice" $oidc.additionalScopes -}}
{{- join " " $oidc.additionalScopes -}}
{{- else -}}
{{- $oidc.additionalScopes | default "" -}}
{{- end -}}
{{- end }}

{{/*
True when a setting is configured, either inline or through a secretKeyRef.

Usage:
  include "solidtime.hasValue" (dict "pair" .Values.solidtime.config.sso.oidc.issuer)
*/}}
{{- define "solidtime.hasValue" -}}
{{- $pair := .pair -}}
{{- if kindIs "map" $pair -}}
{{- if or $pair.value $pair.secretKeyRef -}}true{{- end -}}
{{- else if $pair -}}
true
{{- end -}}
{{- end }}
