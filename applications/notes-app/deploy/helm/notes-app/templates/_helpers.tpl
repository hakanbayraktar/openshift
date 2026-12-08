{{/* Common labels; call with (dict "root" $ "name" "notes-api" "component" "api") */}}
{{- define "notes-app.labels" -}}
app.kubernetes.io/name: {{ .name }}
app.kubernetes.io/component: {{ .component }}
app.kubernetes.io/part-of: notes-app
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/managed-by: {{ .root.Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .root.Chart.Name .root.Chart.Version | replace "+" "_" }}
{{- end -}}

{{/* Pod template labels; selectors use app.kubernetes.io/name only. */}}
{{- define "notes-app.podLabels" -}}
app.kubernetes.io/name: {{ .name }}
app.kubernetes.io/component: {{ .component }}
app.kubernetes.io/part-of: notes-app
{{- end -}}

{{/* Restricted security context shared by all containers. */}}
{{- define "notes-app.securityContext" -}}
allowPrivilegeEscalation: false
runAsNonRoot: true
capabilities:
  drop: ["ALL"]
seccompProfile:
  type: RuntimeDefault
{{- end -}}

{{/* Image for a component: ImageStream tag when building, otherwise the value. */}}
{{- define "notes-app.image" -}}
{{- if .root.Values.build.enabled -}}
{{ .name }}:latest
{{- else -}}
{{ required (printf "%s image is required when build.enabled=false" .name) .image }}
{{- end -}}
{{- end -}}

{{/* image.openshift.io/triggers annotation value for a component. */}}
{{- define "notes-app.trigger" -}}
[{"from":{"kind":"ImageStreamTag","name":"{{ .name }}:latest"},"fieldPath":"spec.template.spec.containers[?(@.name==\"{{ .name }}\")].image"}]
{{- end -}}
