{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "certmanager-issuer.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "certmanager-issuer.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified job name.
*/}}
{{- define "certmanager-issuer.jobname" -}}
{{- $name := printf "%s-issuer" .Release.Name | trunc 55 | trimSuffix "-" -}}
{{- printf "%s-%s" $name ( include "certmanager-issuer.jobNameSuffix" . ) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Returns the http01 solver's ingress class field. Takes the IngressClass as paramter.
If the IngressClass is "none", the field is not set.
  See: https://cert-manager.io/docs/configuration/acme/http01/#ingressclassname

For backwards compatibility, the default is to use the legacy class attribute.
It is still required by some ingress providers, such as GKE Ingress.
  See: https://docs.gitlab.com/charts/releases/7_0.html#bundled-certmanager
*/}}
{{- define "certmanager-issuer.http01.ingress.class.spec" -}}
{{- $ingressCfg := dict "global" ($.Values.global).ingress "local" .ingress "context" $ -}}
{{- $ingressClassName := include "ingress.class.name" $ingressCfg -}}
{{- if ne "none" $ingressClassName -}}
{{-   $useNewIngressClassNameField := $ingressCfg.values.global.useNewIngressForCerts | default false -}}
{{-   if $useNewIngressClassNameField -}}
ingressClassName: {{ $ingressClassName }}
{{-   else -}}
class: {{ $ingressClassName }}
{{-   end -}}
{{- end -}}
{{- end -}}

{{/*

Job names will be suffixed by a hash that is based on the chart's app version and the chart's
values (which also might contain the global.gitlabVersion) to make sure that
the job is run at least once everytime GitLab is updated.

In order to make sure that the hash is stable for `helm template`
and `helm upgrade --install`, we need to remove the `local` block injected
by the template file `charts/gitlab/templates/_databaseDatamodel.tpl`.

This local block contains the values of the Helm "built-in object"
(see https://helm.sh/docs/chart_template_guide/builtin_objects) which would
result in different hash values due to fields like `Release.IsUpgrade`,
`Release.IsInstall` and especially `Release.Revision`.
*/}}
{{- define "certmanager-issuer.jobNameSuffix" -}}
{{- $values := unset ( deepCopy .Values ) "local" -}}
{{- printf "%s-%s-%s" .Chart.Version .Chart.AppVersion ( $values | toYaml | b64enc ) | sha256sum | trunc 7 -}}
{{- end -}}

{{/*
  A helper template for collecting and inserting the imagePullSecrets.

  It expects a dictionary with two entries:
    - `global` which contains global image settings, e.g. .Values.global.image
    - `local` which contains local image settings, e.g. .Values.image
*/}}
{{- define "certmanager-issuer.image.pullSecrets" -}}
{{- $pullSecrets := default (list) .global.pullSecrets -}}
{{- if $pullSecrets }}
imagePullSecrets:
{{-   range $index, $entry := $pullSecrets }}
- name: {{ $entry.name }}
{{-   end }}
{{- end }}
{{- end -}}

{{/*
Return priorityClassName for Pod definitions
*/}}
{{- define "certmanager-issuer.priorityClassName" -}}
{{- $pcName := (.Values.global).priorityClassName -}}
{{- if $pcName }}
priorityClassName: {{ $pcName }}
{{- end -}}
{{- end -}}


{{/*
Constructs helper image value.
Format:
  {{ include "gitlab.helper.image" (dict "context" . "image" "<image context>") }}
*/}}
{{- define "gitlab.helper.image" -}}
{{- $gitlabVersion := "" -}}
{{- if (.context.Values.global).gitlabVersion -}}
{{-   $gitlabVersion = include "gitlab.parseAppVersion" (dict "appVersion" (.context.Values.global).gitlabVersion "prepend" "true") -}}
{{- end -}}
{{- $tag := coalesce .image.tag $gitlabVersion "master" -}}
{{- $tagSuffix := include "gitlab.image.tagSuffix" .context -}}
{{- printf "%s:%s%s" .image.repository $tag $tagSuffix -}}
{{- end -}}

{{/*
Constructs kubectl image value.
*/}}
{{- define "gitlab.kubectl.image" -}}
{{- include "gitlab.helper.image" (dict "context" . "image" (.Values.global).kubectl.image) -}}
{{- end -}}

{{/*
Allow configuring a standard suffix on all images in chart
*/}}
{{- define "gitlab.image.tagSuffix" -}}
{{- if hasKey . "Values" -}}
{{ (.Values.global).image.tagSuffix }}
{{- else if hasKey . "global" -}}
{{ .global.image.tagSuffix }}
{{- else }}
""
{{- end -}}
{{- end -}}

{{/*
  A helper template for inserting imagePullPolicy.

  It expects a dictionary with two entries:
    - `global` which contains global image settings, e.g. .Values.global.image
    - `local` which contains local image settings, e.g. .Values.image
*/}}
{{- define "gitlab.image.pullPolicy" -}}
{{- $pullPolicy := .global.pullPolicy -}}
{{- if $pullPolicy }}
imagePullPolicy: {{ $pullPolicy | quote }}
{{- end -}}
{{- end -}}
