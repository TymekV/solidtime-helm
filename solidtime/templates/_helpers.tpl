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
Selector labels
*/}}
{{- define "solidtime.selectorLabels" -}}
app.kubernetes.io/name: {{ include "solidtime.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
App selector labels
*/}}
{{- define "solidtime.app.selectorLabels" -}}
{{ include "solidtime.selectorLabels" }}
app.kubernetes.io/component: app
{{- end }}

{{/*
Scheduler selector labels
*/}}
{{- define "solidtime.scheduler.selectorLabels" -}}
{{ include "solidtime.selectorLabels" }}
app.kubernetes.io/component: scheduler
{{- end }}

{{/*
Queue selector labels
*/}}
{{- define "solidtime.queue.selectorLabels" -}}
{{ include "solidtime.selectorLabels" }}
app.kubernetes.io/component: queue
{{- end }}
