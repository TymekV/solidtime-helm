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
{{- $items := list -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "DB_URL" "path" "solidtime.config.database.url" "pair" $config.database.url)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_ACCESS_KEY_ID" "path" "solidtime.config.filesystem.accessKeyId" "pair" $filesystem.accessKeyId)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_SECRET_ACCESS_KEY" "path" "solidtime.config.filesystem.secretAccessKey" "pair" $filesystem.secretAccessKey)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_REGION" "path" "solidtime.config.filesystem.region" "pair" $filesystem.region)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_BUCKET" "path" "solidtime.config.filesystem.bucket" "pair" $filesystem.bucket)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_ENDPOINT" "path" "solidtime.config.filesystem.endpoint" "pair" $filesystem.endpoint)) -}}
{{- $items = append $items (include "solidtime.secretEnv" (dict "name" "S3_URL" "path" "solidtime.config.filesystem.url" "pair" $filesystem.url)) -}}
{{- join "" $items | trim -}}
{{- end }}
