{{/*
Expand the name of the chart.
*/}}
{{- define "app-template.name" -}}
{{- .Values.app.name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Full name: app-environment
*/}}
{{- define "app-template.fullname" -}}
{{- printf "%s-%s" .Values.app.name .Values.app.environment | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to all resources
*/}}
{{- define "app-template.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | quote }}
app.kubernetes.io/name: {{ .Values.app.name | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
app.kubernetes.io/component: application
platform.company.io/team: {{ .Values.app.team | quote }}
platform.company.io/environment: {{ .Values.app.environment | quote }}
platform.company.io/owner: {{ .Values.app.owner | quote }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "app-template.selectorLabels" -}}
app.kubernetes.io/name: {{ .Values.app.name | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end }}

{{/*
Service account name
*/}}
{{- define "app-template.serviceAccountName" -}}
{{- if .Values.serviceAccount.name }}
{{- .Values.serviceAccount.name }}
{{- else }}
{{- include "app-template.fullname" . }}
{{- end }}
{{- end }}

{{/*
Namespace name
*/}}
{{- define "app-template.namespace" -}}
{{- printf "%s-%s" .Values.app.name .Values.app.environment }}
{{- end }}
