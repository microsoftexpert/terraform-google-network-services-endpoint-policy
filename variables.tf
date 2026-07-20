# variables.tf — terraform-google-network-services-endpoint-policy
#
# Standalone module: single keystone `google_network_services_endpoint_policy.this`. Verified
# against the live `hashicorp/google ~> 7.0` schema (v7.39.0, provider_doc_id 12684005).
#
# GLOBAL ONLY — no `location` argument exists at all; confirmed `id` format hardcodes "global":
# `projects/{{project}}/locations/global/endpointPolicies/{{name}}`.
#
# NO `project` VARIABLE — house rule.

variable "name" {
 description = <<-EOT
 Name of the EndpointPolicy resource (`google_network_services_endpoint_policy.this.name`).
 Required.

 Force-new: part of this resource's own `id`
 (`projects/{{project}}/locations/global/endpointPolicies/{{name}}`).
 EOT
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name: must be a non-empty string."
 }
}

variable "type" {
 description = <<-EOT
 The type of endpoint this policy applies to (`google_network_services_endpoint_policy.this.type`).
 Required. "Primarily used to validate the configuration." Confirmed closed enum:
 `SIDECAR_PROXY`, `GRPC_SERVER`.
 EOT
 type = string

 validation {
 condition = contains(["SIDECAR_PROXY", "GRPC_SERVER"], var.type)
 error_message = "type: must be one of \"SIDECAR_PROXY\" or \"GRPC_SERVER\"."
 }
}

variable "endpoint_matcher" {
 description = <<-EOT
 Matcher selecting which endpoints this policy applies to
 (`google_network_services_endpoint_policy.this.endpoint_matcher`). Required.

 `metadata_label_matcher.metadata_label_match_criteria` — required closed enum `MATCH_ANY` |
 `MATCH_ALL`, specifying how the label list below is matched.

 `metadata_label_matcher.metadata_labels` — optional list of `{ label_name, label_value }` pairs
 matched against xDS Node Metadata presented by the live sidecar/gRPC-server workload.

 TWO DISTINCT EMPTY-MATCH SCENARIOS — do not conflate them:
 (1) Google's own confirmed "Empty Match" executable example sets
 `metadata_label_match_criteria = "MATCH_ANY"` with `metadata_labels` entirely omitted — this is
 a deliberate, officially-documented pattern meaning "match every endpoint unconditionally," NOT
 a mistake.
 (2) The real silent-failure risk runs the other direction: supplying NON-empty
 `metadata_labels` entries whose `label_name`/`label_value` do not actually correspond to any
 real xDS Node Metadata key/value pair emitted by any live workload (a typo, or a workload
 missing the expected metadata annotation) — this plans and applies cleanly but silently
 enforces the policy on zero real endpoints. Terraform cannot detect this at plan time.
 EOT
 type = object({
 metadata_label_matcher = object({
 metadata_label_match_criteria = string
 metadata_labels = optional(list(object({
 label_name = string
 label_value = string
 })), [])
 })
 })

 validation {
 condition = contains(["MATCH_ANY", "MATCH_ALL"], var.endpoint_matcher.metadata_label_matcher.metadata_label_match_criteria)
 error_message = "endpoint_matcher: metadata_label_matcher.metadata_label_match_criteria must be one of \"MATCH_ANY\" or \"MATCH_ALL\"."
 }
}

variable "labels" {
 description = <<-EOT
 Labels applied to the policy. Non-authoritative per the provider. GCP label keys/values must be
 lowercase; contain only lowercase letters, numbers, underscores, or hyphens; 63 chars max each.
 EOT
 type = map(string)
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.labels: can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))
 ])
 error_message = "labels: keys must start with a lowercase letter and contain only lowercase letters, numbers, underscores, or hyphens (max 63 chars); values must match the same character set (max 63 chars)."
 }
}

variable "description" {
 description = <<-EOT
 Free-text description of the policy (`google_network_services_endpoint_policy.this.description`).
 Optional; defaults to `null`. Confirmed server-side ceiling of 1024 characters.
 EOT
 type = string
 default = null
}

variable "authorization_policy" {
 description = <<-EOT
 URL of an AuthorizationPolicy resource that applies authorization policies to inbound traffic
 at the matched endpoints (`google_network_services_endpoint_policy.this.authorization_policy`).
 Optional; defaults to `null`.

 CONFIRMED REAL CONSUMER RELATIONSHIP (not named in this module's original authoring brief):
 consumes the already-shipped `terraform-google-network-security-authz-policy` module's `id` output
 (that module exposes only `id`/`name`, no `self_link` — confirmed by reading its own
 outputs.tf).
 EOT
 type = string
 default = null
}

variable "server_tls_policy" {
 description = <<-EOT
 URL of a ServerTlsPolicy resource determining the authentication policy applied to terminate
 inbound traffic (`google_network_services_endpoint_policy.this.server_tls_policy`). Optional;
 defaults to `null`.

 CONFIRMED REAL CONSUMER RELATIONSHIP: consumes the already-shipped
 `terraform-google-server-tls-policy` module's `id` output (confirmed no `self_link` on that resource
 either).

 SECURE-BY-DEFAULT NOTE: this resource's own schema has NO mode/enum field controlling mTLS
 strictness (no "STRICT"/"PERMISSIVE" value anywhere on
 `google_network_services_endpoint_policy`) — the actual strictness knobs
 (`allow_open`/`mtls_policy`/`client_validation_ca`) live one level down, on the referenced
 ServerTlsPolicy resource. Leaving this variable `null` means NO mTLS enforcement is applied to
 endpoints matched by this policy — a silent, cleanly-applying gap. Always wire this explicitly
 for SIDECAR_PROXY/GRPC_SERVER policies handling sensitive traffic.
 EOT
 type = string
 default = null
}

variable "client_tls_policy" {
 description = <<-EOT
 URL of a ClientTlsPolicy resource specifying the authentication for traffic from the proxy to
 the actual endpoints (`google_network_services_endpoint_policy.this.client_tls_policy`).
 Optional; defaults to `null`.

 CONFIRMED REAL CONSUMER RELATIONSHIP: consumes the already-shipped
 `terraform-google-client-tls-policy` module's `id` output (confirmed no `self_link` on that resource
 either).
 EOT
 type = string
 default = null
}

variable "traffic_port_selector" {
 description = <<-EOT
 Port selector for the matched endpoints
 (`google_network_services_endpoint_policy.this.traffic_port_selector`). Optional; defaults to
 `null` — "If no port selector is provided, the matched config is applied to all ports."

 The parent block itself is optional, but once supplied, its one nested field `ports` is
 required-within-the-block (do not conflate the two levels of optionality). An empty `ports`
 list is itself a legitimate value meaning "all ports selected," per the resource's own
 confirmed description.
 EOT
 type = object({
 ports = list(string)
 })
 default = null
}

variable "deletion_policy" {
 description = <<-EOT
 Whether Terraform is prevented from destroying this policy
 (`google_network_services_endpoint_policy.this.deletion_policy`). One of `"DELETE"`,
 `"ABANDON"`, or `"PREVENT"`.

 Defaults to `"PREVENT"` — an explicit house extension over the provider's own native `"DELETE"`
 default: an accidentally destroyed endpoint policy silently reverts matched sidecar/gRPC-server
 endpoints to unpoliced traffic handling (no mTLS, no authorization policy, no port
 restriction) — a real security blast radius, not merely a connectivity inconvenience.
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for `google_network_services_endpoint_policy.this`.
 Confirmed against the live schema: all three operations default to 30 minutes.
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
