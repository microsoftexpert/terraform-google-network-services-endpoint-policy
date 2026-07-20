# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

module "endpoint_policy" {
 source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

 name = "casey-prod-endpoint-policy"
 type = "SIDECAR_PROXY"

 endpoint_matcher = {
 metadata_label_matcher = {
 # Google's own "Empty Match" pattern: MATCH_ANY with no metadata_labels matches every endpoint.
 metadata_label_match_criteria = "MATCH_ANY"
 }
 }
}

output "endpoint_policy_id" {
 value = module.endpoint_policy.id
}
