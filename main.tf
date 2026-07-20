# main.tf — terraform-google-network-services-endpoint-policy
#
# Standalone module: single keystone resource. endpoint_matcher/metadata_label_matcher are
# rendered as required nested blocks (not dynamic, since endpoint_matcher itself is Required);
# metadata_labels and traffic_port_selector are optional repeatable/singular sub-blocks rendered
# via dynamic. Does NOT emit `project` or `location` (global-only, no location concept).

resource "google_network_services_endpoint_policy" "this" {
 name = var.name
 type = var.type

 description = try(var.description, null)
 authorization_policy = try(var.authorization_policy, null)
 server_tls_policy = try(var.server_tls_policy, null)
 client_tls_policy = try(var.client_tls_policy, null)
 deletion_policy = var.deletion_policy
 labels = var.labels

 endpoint_matcher {
 metadata_label_matcher {
 metadata_label_match_criteria = var.endpoint_matcher.metadata_label_matcher.metadata_label_match_criteria

 dynamic "metadata_labels" {
 for_each = try(var.endpoint_matcher.metadata_label_matcher.metadata_labels, [])
 content {
 label_name = metadata_labels.value.label_name
 label_value = metadata_labels.value.label_value
 }
 }
 }
 }

 dynamic "traffic_port_selector" {
 for_each = var.traffic_port_selector != null ? [var.traffic_port_selector]: []
 content {
 ports = traffic_port_selector.value.ports
 }
 }

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
