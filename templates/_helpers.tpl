{{/*
Expand the name of the chart.
*/}}
{{- define "gitlab-agent.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "gitlab-agent.fullname" -}}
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
{{- define "gitlab-agent.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "gitlab-agent.labels" -}}
helm.sh/chart: {{ include "gitlab-agent.chart" . }}
{{ include "gitlab-agent.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- if .Values.additionalLabels }}
{{ toYaml .Values.additionalLabels }}
{{- end -}}
{{- end }}

{{/*
Agent Pod labels with Json format
*/}}
{{- define "gitlab-agent.agentPodLabels" -}}
{{- $labels := (include "gitlab-agent.labels" . | fromYaml) -}}
{{- if .Values.podLabels }}
{{- $labels = merge $labels .Values.podLabels -}}
{{- end }}
{{- $labels | toYaml -}}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "gitlab-agent.selectorLabels" -}}
app.kubernetes.io/name: {{ include "gitlab-agent.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
agentPodSelectorLabelsStr returns a string of the agentPodLabels in the format of key1=value1,key2=value2
*/}}
{{- define "gitlab-agent.agentPodSelectorLabelsStr" -}}
{{- $labels := (include "gitlab-agent.agentPodLabels" . | fromYaml ) -}}
{{- $labelSelector := "" -}}
{{- range $key, $value := $labels }}
{{- if $labelSelector }}{{ $labelSelector = printf "%s,%s=%s" $labelSelector $key $value }}{{ else }}{{ $labelSelector = printf "%s=%s" $key $value }}{{ end }}
{{- end -}}
{{- $labelSelector -}}
{{- end -}}

{{/*
Own Private API Scheme
*/}}
{{- define "gitlab-agent.ownPrivateApi.scheme" -}}
{{- printf "%s" (ternary "grpcs" "grpc" (eq $.Values.config.privateApi.tls.enabled true)) -}}
{{- end }}

{{/*
Secret Name
*/}}
{{- define "gitlab-agent.secretName" -}}
{{- if .Values.config.secretName }}
{{- .Values.config.secretName }}
{{- else }}
{{- printf "%s-secret" (include "gitlab-agent.fullname" .) -}}
{{- end }}
{{- end }}

{{/*
Common annotations
*/}}
{{- define "gitlab-agent.annotations" -}}
{{- $ := index . 0 }}
{{- $annotations := index . 1 }}
{{- $observabilityEnabled := ($.Values.config.observability).enabled }}
{{- $token := $.Values.config.token }}
{{- /*
If observability is disabled, always remove the prometheus annotations to avoid Prometheus scraping a closed port
*/ -}}
{{- if (not $observabilityEnabled) }}
{{- $annotations := unset $annotations "prometheus.io/path" }}
{{- $annotations := unset $annotations "prometheus.io/port" }}
{{- $annotations := unset $annotations "prometheus.io/scrape" }}
{{- end }}
{{- with $token }}
{{ printf "checksum/token: %s" (. | sha256sum) }}
{{- end }}
{{- with $annotations }}
{{ toYaml $annotations }}
{{- end }}
{{- if and (not $token) (not $annotations) }}
{{ printf "{}" -}}
{{- end }}
{{- end }}

{{/*
Observability TLS Secret Name
*/}}
{{- define "gitlab-agent.observabilitySecretName" -}}
{{- $name := (((.Values.config.observability).tls).secret).name }}
{{- if $name }}
{{-   $name }}
{{- else }}
{{-   printf "%s-observability" (include "gitlab-agent.fullname" .) -}}
{{- end }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "gitlab-agent.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "gitlab-agent.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Expand the OCS service account name.
*/}}
{{- define "gitlab-agent.ocs.serviceAccountName" -}}
{{- printf "%s-ocs-scanning-pod-sa" (include "gitlab-agent.fullname" .) }}
{{- end }}

{{/*
Expand the OCS Role name.
*/}}
{{- define "gitlab-agent.ocs.roleName" -}}
{{- printf "%s:ocs"  (include "gitlab-agent.fullname" .) }}
{{- end }}

{{/*
Expand the OCS ClusterRole name.
*/}}
{{- define "gitlab-agent.ocs.clusterRoleName" -}}
{{- printf "%s:%s:ocs" .Release.Namespace (include "gitlab-agent.fullname" .) }}
{{- end }}

{{/*
Expand the OCS ClusterRoleBinding name.
*/}}
{{- define "gitlab-agent.ocs.clusterRoleBindingName" -}}
{{- printf "%s:%s:ocs" .Release.Namespace (include "gitlab-agent.fullname" .) }}
{{- end }}

{{/*
Returns if the OCS is enabled
*/}}
{{- define "gitlab-agent.ocs.enabled" -}}
{{- if (.Values.config.operational_container_scanning).enabled -}}
"true"
{{- else -}}
"false"
{{- end -}}
{{- end -}}

{{/*
Service name
*/}}
{{- define "gitlab-agent.serviceName" -}}
{{- printf "%s-service" (include "gitlab-agent.fullname" . | trunc 60) -}}
{{- end }}

{{/*
Ingress name
*/}}
{{- define "gitlab-agent.ingressName" -}}
{{- printf "%s-ingress" (include "gitlab-agent.fullname" .) -}}
{{- end }}

{{/*
Cert Manager Annotations
*/}}
{{- define "gitlab-agent.cert_manager_annotations" -}}
{{- if (.Values.global).ingress.configureCertManager -}}
cert-manager.io/issuer: "{{ .Release.Name }}-issuer"
{{-   if not (.Values.global).ingress.useNewIngressForCerts }}
acme.cert-manager.io/http01-edit-in-place: "true"
{{-   end -}}
{{- end -}}
{{- end -}}

{{/*
Returns the secret name for the Secret containing the TLS certificate and key.
Uses `ingress.tls.secretName` first and falls back to `ingress.tls.secretName`
if there is a shared tls secret for all ingresses.
*/}}
{{- define "gitlab-agent.tlsSecretName" -}}
{{- $secretName := "" -}}
{{- if (.Values.global).ingress.configureCertManager -}}
{{- $secretName = (printf "%s-kas-tls" .Release.Name) -}}
{{- else -}}
{{- $secretName = (include "gitlab-agent.wildcard-self-signed-cert-name" .) -}}
{{- end -}}
{{- $secretName -}}
{{- end -}}

{{/* selfsigned cert for when other options aren't provided */}}
{{- define "gitlab-agent.wildcard-self-signed-cert-name" -}}
{{- default (printf "%s-wildcard-tls" .Release.Name) (.Values.global).ingress.tls.secretName -}}
{{- end -}}

{{/*
Returns the IngressClass name.

If the `ingress.class` value is invalid, the IngressClass name is set
to the release name suffixed with `-nginx`.

Ref: https://gitlab.com/gitlab-org/charts/gitlab/-/blob/master/templates/_ingress.tpl
*/}}
{{- define "ingress.class.name" -}}
{{-   if kindIs "invalid" (.Values.global).ingress.class -}}
{{-     printf "%s-nginx" .Release.Name -}}
{{-   else -}}
{{-     (.Values.global).ingress.class -}}
{{-   end -}}
{{- end -}}


{{/*
Returns the http01 solver's ingress class field. Takes the IngressClass as parameter.
If the IngressClass is "none", the field is not set.
  See: https://cert-manager.io/docs/configuration/acme/http01/#ingressclassname

For backwards compatibility, the default is to use the legacy class attribute.
It is still required by some ingress providers, such as GKE Ingress.
  See: https://docs.gitlab.com/charts/releases/7_0.html#bundled-certmanager

Ref: https://gitlab.com/gitlab-org/charts/gitlab/-/blob/master/charts/certmanager-issuer/templates/_helpers.tpl
*/}}
{{- define "certmanager-issuer.http01.ingress.class.spec" -}}
{{- $ingressClassName := include "ingress.class.name" . -}}
{{- if ne "none" $ingressClassName -}}
{{-   if (.Values.global).ingress.useNewIngressForCerts | default false -}}
ingressClassName: {{ $ingressClassName }}
{{-   else -}}
class: {{ $ingressClassName }}
{{-   end -}}
{{- end -}}
{{- end -}}
