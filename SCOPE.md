# SCOPE.md — terraform-google-network-services-endpoint-policy

## Design intent

EndpointPolicy is the client-side traffic policy actually enforcing mTLS/authorization/port
restrictions on Cloud Service Mesh workload endpoints matched by `endpoint_matcher` — distinct
from the server-side routing resources (tcp-route/tls-route/http-route/grpc-route) in this same
batch, which decide WHERE traffic goes, while this resource decides HOW traffic at the matched
endpoints must be secured/restricted once it arrives.

## In scope

- `google_network_services_endpoint_policy.this` (single keystone, standalone).

## Out of scope / consumed by id

- `terraform-google-network-security-authz-policy` — consumed via `authorization_policy` (`.id`, no
  `self_link` on either side — confirmed by reading that module's own outputs.tf).
- `terraform-google-server-tls-policy` — consumed via `server_tls_policy` (`.id`, no `self_link`).
- `terraform-google-client-tls-policy` — consumed via `client_tls_policy` (`.id`, no `self_link`).

None of these three consumer relationships were named in this module's original authoring brief —
all three were discovered this session by reading the live schema directly.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `authorization_policy` | `string` (`.id` form) | `terraform-google-network-security-authz-policy` |
| `server_tls_policy` | `string` (`.id` form) | `terraform-google-server-tls-policy` |
| `client_tls_policy` | `string` (`.id` form) | `terraform-google-client-tls-policy` |

## 🔑 Required IAM Roles

- `roles/networkservices.admin` — confirmed this session against Google's own IAM
  roles-permissions reference; no separate per-resource-type admin role exists.

## ☁️ GCP Prerequisites

- `networkservices.googleapis.com` enabled on the target project. This resource is global-only —
  no location/region prerequisite applies. If wiring `server_tls_policy`/`client_tls_policy`/
  `authorization_policy`, those sibling resources must exist first.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/locations/global/endpointPolicies/{{name}}` | Operational reference |
| `name` | Echoes `var.name` | Operational reference |

`self_link` is NOT exported — confirmed absent from this resource's schema.

## Provider gotchas

- **Global-only scoping** — no `location` argument exists at all.
- **No `self_link` attribute** — confirmed absent from the Attributes Reference.
- **Real cross-module consumer relationships** to `terraform-google-network-security-authz-policy` /
  `terraform-google-server-tls-policy` / `terraform-google-client-tls-policy` — none named in the original
  brief, all confirmed this session against the live schema.
- **Two distinct `metadata_labels` empty-match scenarios**, documented separately: (1) Google's
  own "Empty Match" example (`MATCH_ANY` with no `metadata_labels`) intentionally matches every
  endpoint; (2) non-empty but mismatched `label_name`/`label_value` pairs plan/apply cleanly while
  matching zero real endpoints — a genuine silent-failure risk distinct from (1).
- **Reframed mTLS-strictness note**: this resource's own schema has NO STRICT/PERMISSIVE mode
  field — that lives on the referenced ServerTlsPolicy. This resource's contribution is purely
  referential: whether `server_tls_policy`/`client_tls_policy` are wired at all.

## Design decisions

- Kept standalone; no natural child collection.
- `deletion_policy` defaults to `"PREVENT"` — an accidentally destroyed endpoint policy silently
  reverts matched endpoints to unpoliced traffic handling, a security blast radius.
