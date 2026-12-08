{{- define "abyss-app.namespace" -}}
{{- $ns := .Values.namespace | default dict -}}
{{- if $ns.name -}}
{{- $ns.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Values.app .Values.environment | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "abyss-app.host" -}}
{{- $ingress := .Values.ingress | default dict -}}
{{- if $ingress.host -}}
{{- $ingress.host -}}
{{- else if eq .Values.environment "prod" -}}
{{- printf "%s.abyssworks.dev" .Values.app -}}
{{- else -}}
{{- printf "%s-preview.abyssworks.dev" .Values.app -}}
{{- end -}}
{{- end -}}

{{- define "abyss-app.labels" -}}
abyssworks.dev/project: {{ .Values.app | quote }}
abyssworks.dev/environment: {{ .Values.environment | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | quote }}
{{- end -}}

{{- define "abyss-app.selectorLabels" -}}
{{- if .Values.selectorLabels -}}
{{- toYaml .Values.selectorLabels -}}
{{- else -}}
app: {{ .Values.app | quote }}
{{- end -}}
{{- end -}}

{{- define "abyss-app.priorityClassName" -}}
{{- if .Values.priorityClassName -}}
{{- .Values.priorityClassName -}}
{{- else if eq .Values.environment "prod" -}}
app-prod
{{- else -}}
batch-low
{{- end -}}
{{- end -}}

{{- define "abyss-app.cnpgClusterName" -}}
{{- $db := .Values.database | default dict -}}
{{- $cnpg := $db.cnpg | default dict -}}
{{- if $cnpg.name -}}
{{- $cnpg.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-db" .Values.app | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "abyss-app.cnpgSecretName" -}}
{{- $db := .Values.database | default dict -}}
{{- $cnpg := $db.cnpg | default dict -}}
{{- if $cnpg.secretName -}}
{{- $cnpg.secretName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-app" (include "abyss-app.cnpgClusterName" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "abyss-app.tlsSecretName" -}}
{{- $ingress := .Values.ingress | default dict -}}
{{- $tls := $ingress.tls | default dict -}}
{{- if $tls.secretName -}}
{{- $tls.secretName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-tls" .Values.app | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "abyss-app.defaultNodeSelector" -}}
kubernetes.io/hostname: oci-node
{{- end -}}

{{- define "abyss-app.defaultLifecycle" -}}
preStop:
  exec:
    command:
      - /bin/sh
      - -c
      - sleep 5
{{- end -}}

{{- define "abyss-app.defaultReadinessProbe" -}}
{{- $port := (.Values.service | default dict).targetPort | default 3000 -}}
httpGet:
  path: /api/health
  port: {{ $port }}
periodSeconds: 10
timeoutSeconds: 5
{{- end -}}

{{- define "abyss-app.defaultLivenessProbe" -}}
{{- $port := (.Values.service | default dict).targetPort | default 3000 -}}
tcpSocket:
  port: {{ $port }}
periodSeconds: 20
timeoutSeconds: 5
failureThreshold: 6
{{- end -}}

{{- define "abyss-app.defaultCurlPodSecurityContext" -}}
runAsNonRoot: true
runAsUser: 100
runAsGroup: 101
seccompProfile:
  type: RuntimeDefault
{{- end -}}

{{- define "abyss-app.imageRef" -}}
{{- $repo := .repository -}}
{{- $tag := printf "%v" .tag -}}
{{- if hasPrefix "sha256:" $tag -}}
{{- printf "%s@%s" $repo $tag -}}
{{- else if hasPrefix "@sha256:" $tag -}}
{{- printf "%s%s" $repo $tag -}}
{{- else -}}
{{- printf "%s:%s" $repo $tag -}}
{{- end -}}
{{- end -}}
