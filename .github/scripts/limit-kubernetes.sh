#!/usr/bin/env bash
# Only let Renovate propose Kubernetes versions that the pinned KubeOne supports.
# CONFIG_FILE is the Renovate config of this run, set by the shared workflow.
set -euo pipefail

kubeone_version=$(sed -nE 's/^KUBEONE_VERSION[[:space:]]*:?=[[:space:]]*"?([0-9.]+)"?.*/\1/p' Makefile | head -n1)
[ -n "$kubeone_version" ] || { echo "::error::KUBEONE_VERSION not found"; exit 1; }
max=$(curl -fsSL "https://raw.githubusercontent.com/kubermatic/kubeone/v${kubeone_version}/pkg/apis/kubeone/validation/validation.go" \
  | sed -nE 's/.*MaximumSupportedVersion = "([0-9]+\.[0-9]+)".*/\1/p')
[ -n "$max" ] || { echo "::error::MaximumSupportedVersion not found for KubeOne ${kubeone_version}"; exit 1; }
allowed="<1.$(( ${max#*.} + 1 )).0"
echo "KubeOne ${kubeone_version} supports up to Kubernetes ${max} -> allowedVersions ${allowed}"

jq --arg allowed "$allowed" '.packageRules += [{
    matchDepNames: ["kubernetes"],
    matchDatasources: ["github-releases"],
    allowedVersions: $allowed
  }]' "$CONFIG_FILE" > "${CONFIG_FILE}.tmp"
mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"
