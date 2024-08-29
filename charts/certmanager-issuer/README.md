# certmanager-issuer

![Version: 0.1.0](https://img.shields.io/badge/Version-0.1.0-informational?style=flat-square) ![AppVersion: 0.2.2](https://img.shields.io/badge/AppVersion-0.2.2-informational?style=flat-square)

Configuration Job to add LetsEncrypt Issuer to cert-manager

**Homepage:** <https://about.gitlab.com/>

## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| GitLab Inc. | <support@gitlab.com> |  |

## Source Code

* <https://gitlab.com/gitlab-org/charts/gitlab/tree/master/charts/certmanager-issuer>
* <https://gitlab.com/gitlab-org/build/CNG/tree/master/kubectl>
* <https://github.com/jetstack/cert-manager>

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| server | string | `"https://acme-v02.api.letsencrypt.org/directory"` |  |
| rbac.create | bool | `true` |  |
| resources.requests.cpu | string | `"50m"` |  |
| priorityClassName | string | `""` |  |
| common.labels | object | `{}` |  |
| useNewIngressForCerts | bool | `false` |  |
