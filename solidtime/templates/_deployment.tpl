{{/*
Generic Deployment for a solidtime container mode.

All solidtime components run the very same image; the service that is started
inside the container is chosen with the CONTAINER_MODE environment variable
(http, scheduler, worker, horizon, ...).

Usage:
  include "solidtime.deployment" (dict
    "root" $
    "component" "app"
    "config" .Values.app
    "containerMode" "http"
    "containerPort" 8000        # optional, only http mode exposes a port
    "workerCommand" "..."       # optional, required by CONTAINER_MODE=worker
  )
*/}}
{{- define "solidtime.deployment" -}}
{{- $root := .root -}}
{{- $component := .component -}}
{{- $componentValues := .config | default dict -}}
{{- $name := printf "%s-%s" (include "solidtime.fullname" $root) $component -}}
{{- $labels := include "solidtime.component.labels" (dict "root" $root "component" $component) -}}
{{- $selectorLabels := include "solidtime.component.selectorLabels" (dict "root" $root "component" $component) -}}
{{- $image := $root.Values.solidtime.image -}}
{{- $resources := $componentValues.resources | default $root.Values.resources -}}
{{- $volumeMounts := $componentValues.volumeMounts | default $root.Values.volumeMounts | default list -}}
{{- $volumes := $root.Values.volumes | default list -}}
{{- if eq (include "solidtime.sso.roleMappings.mounts" $root) "true" -}}
{{- $volumeMounts = append $volumeMounts (include "solidtime.sso.roleMappings.volumeMount" $root | fromYaml) -}}
{{- $volumes = append $volumes (include "solidtime.sso.roleMappings.volume" $root | fromYaml) -}}
{{- end -}}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ $name }}
  labels:
    {{- $labels | nindent 4 }}
spec:
  {{- if hasKey $componentValues "replicaCount" }}
  replicas: {{ $componentValues.replicaCount }}
  {{- else if hasKey $root.Values "replicaCount" }}
  replicas: {{ $root.Values.replicaCount }}
  {{- end }}
  {{- with $componentValues.strategy }}
  strategy:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  selector:
    matchLabels:
      {{- $selectorLabels | nindent 6 }}
  template:
    metadata:
      annotations:
        {{- with $root.Values.podAnnotations }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
        checksum/secret: {{ include (print $root.Template.BasePath "/secret.yaml") $root | sha256sum }}
        checksum/config: {{ include (print $root.Template.BasePath "/config.yaml") $root | sha256sum }}
        checksum/sso-role-mappings: {{ include (print $root.Template.BasePath "/sso-role-mappings.yaml") $root | sha256sum }}
      labels:
        {{- $selectorLabels | nindent 8 }}
        {{- with $root.Values.podLabels }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
    spec:
      {{- with $root.Values.imagePullSecrets }}
      imagePullSecrets:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $root.Values.podSecurityContext }}
      securityContext:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      containers:
        - name: {{ $component }}
          {{- with $root.Values.securityContext }}
          securityContext:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          image: "{{ $image.repository }}:{{ $image.tag | default $root.Chart.AppVersion }}"
          imagePullPolicy: {{ $image.pullPolicy }}
          {{- with .containerPort }}
          ports:
            - name: http
              containerPort: {{ . }}
              protocol: TCP
          {{- end }}
          env:
            - name: CONTAINER_MODE
              value: {{ .containerMode | quote }}
            {{- with .workerCommand }}
            - name: WORKER_COMMAND
              value: {{ . | quote }}
            {{- end }}
            {{- with include "solidtime.secretEnvRefs" $root }}
            {{- . | nindent 12 }}
            {{- end }}
            {{- with $componentValues.extraEnv }}
            {{- toYaml . | nindent 12 }}
            {{- end }}
          envFrom:
            - configMapRef:
                name: {{ include "solidtime.fullname" $root }}-config
            - secretRef:
                name: {{ include "solidtime.fullname" $root }}-secret
          {{- with $componentValues.livenessProbe }}
          livenessProbe:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $componentValues.readinessProbe }}
          readinessProbe:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $componentValues.startupProbe }}
          startupProbe:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $resources }}
          resources:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          {{- with $volumeMounts }}
          volumeMounts:
            {{- toYaml . | nindent 12 }}
          {{- end }}
      {{- with $componentValues.terminationGracePeriodSeconds }}
      terminationGracePeriodSeconds: {{ . }}
      {{- end }}
      {{- with $volumes }}
      volumes:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $root.Values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $root.Values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $root.Values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
{{- end }}
