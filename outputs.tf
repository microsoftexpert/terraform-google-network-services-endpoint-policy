# No `self_link` output: `google_network_services_endpoint_policy` does not expose a `self_link`
# attribute in the live provider schema (confirmed against the provider's own Attributes
# Reference — it lists only `id`, `create_time`, `update_time`, `terraform_labels`,
# `effective_labels`). This is a deliberate, documented deviation from the library's default
# "id then self_link" output ordering, matching the same pattern already established in
# `terraform-google-client-tls-policy` / `terraform-google-server-tls-policy` /
# `terraform-google-network-security-authz-policy`, not an omission.

output "id" {
 description = "Terraform-internal id, format `projects/{{project}}/locations/global/endpointPolicies/{{name}}`."
 value = google_network_services_endpoint_policy.this.id
}

output "name" {
 description = "The policy's name (echoes `var.name`; no distinct self_link is exposed by this resource's schema)."
 value = google_network_services_endpoint_policy.this.name
}
