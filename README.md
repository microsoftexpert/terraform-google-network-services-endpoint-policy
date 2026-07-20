# ☁️ Google Cloud Service Mesh **EndpointPolicy** Terraform Module

> Provisions client-side traffic policy (mTLS/authorization/port restriction) for Cloud Service
> Mesh workload endpoints, targeting `hashicorp/google ~> 7.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC)
![Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- Creates exactly one `google_network_services_endpoint_policy` resource. Where this batch's route
 modules (`tcp-route`/`tls-route`/`http-route`/`grpc-route`) decide **where** traffic goes, this
 resource decides **how** traffic at the matched endpoints must be secured/restricted once it
 arrives.
- This is what actually turns on mTLS between mesh sidecars — but **by reference only**: the
 strictness itself is not a field on this resource; it lives on the referenced ServerTlsPolicy.
- Consumes three already-shipped sibling modules by id: `terraform-google-network-security-authz-policy`,
 `terraform-google-server-tls-policy`, `terraform-google-client-tls-policy` — all three confirmed real
 relationships, discovered this session by reading the live schema directly.

> 💡 **Why it matters:** Routing rules alone don't secure mesh traffic — EndpointPolicy is the
> resource that actually attaches mTLS enforcement, authorization checks, and port scoping to a
> set of matched sidecar/gRPC-server endpoints.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 AUTHZ["terraform-google-network-security-authz-policy"]:::keystone
 SERVER["terraform-google-server-tls-policy"]:::keystone
 CLIENT["terraform-google-client-tls-policy"]:::keystone
 THIS["terraform-google-network-services-endpoint-policy<br/>(this module)"]:::thismodule

 AUTHZ -->|"id, confirmed no self_link on either side"| THIS
 SERVER -->|"id, confirmed no self_link on either side"| THIS
 CLIENT -->|"id, confirmed no self_link on either side"| THIS

 classDef thismodule fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
```

Validated via the Mermaid Chart MCP (`valid: true`). None of these three consumer relationships
were named in this module's original authoring brief — all three were discovered this session by
reading the live provider schema directly.

---

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph Inputs
 NAME["var.name"]
 TYPE["var.type"]
 MATCHER["var.endpoint_matcher"]
 AUTHZ["var.authorization_policy"]
 SERVER["var.server_tls_policy"]
 CLIENT["var.client_tls_policy"]
 end

 KEYSTONE["google_network_services_endpoint_policy.this"]:::keystone

 subgraph Outputs
 ID["id"]
 NM["name"]
 end

 NAME --> KEYSTONE
 TYPE --> KEYSTONE
 MATCHER --> KEYSTONE
 AUTHZ --> KEYSTONE
 SERVER --> KEYSTONE
 CLIENT --> KEYSTONE

 KEYSTONE --> ID
 KEYSTONE --> NM

 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#174EA6,stroke-width:1px;
```

Validated via the Mermaid Chart MCP (`valid: true`).

**Resource inventory:** `google_network_services_endpoint_policy.this` (1 resource).

---

## ✅ Provider / Versions

| Component | Requirement |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` | `~> 7.0` (resolved v7.39.0 during authoring) |
| Provider block | None — the caller configures `google` |

**Schema notes that bite:**
- **No `self_link` attribute** — confirmed absent from the Attributes Reference.
- **Global-only scoping** — no `location` argument exists at all.
- **`type` is a closed enum**: `SIDECAR_PROXY` | `GRPC_SERVER`.
- **`traffic_port_selector` has two levels of optionality** — the block itself is optional, but
 once supplied, its `ports` field is required-within-the-block.
- **Two distinct `metadata_labels` empty-match scenarios** — Google's own "Empty Match" pattern
 (intentional match-everything) vs. a mismatched-label silent-zero-match risk. See Architecture
 Notes.

---

## 🔑 Required IAM Roles

- `roles/networkservices.admin` — confirmed against Google's own IAM roles-permissions reference;
 no separate per-resource-type admin role exists.

---

## ☁️ GCP Prerequisites

- `networkservices.googleapis.com` enabled on the target project. If wiring
 `server_tls_policy`/`client_tls_policy`/`authorization_policy`, those sibling resources must
 exist first.

---

## 📁 Module Structure

```
terraform-google-network-services-endpoint-policy/
├── providers.tf
├── variables.tf # name, type, endpoint_matcher, authorization_policy, server_tls_policy,...
├── main.tf # google_network_services_endpoint_policy.this
├── outputs.tf # id, name — no self_link
├── README.md
├── SCOPE.md
└── examples/
 └── basic/
```

---

## ⚙️ Quick Start

```hcl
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
```

---

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| `authorization_policy` | `string` (`.id` form) | `terraform-google-network-security-authz-policy` |
| `server_tls_policy` | `string` (`.id` form) | `terraform-google-server-tls-policy` |
| `client_tls_policy` | `string` (`.id` form) | `terraform-google-client-tls-policy` |

These three relationships are real and confirmed — unlike the "documented follow-up, not yet
wired" caveat used elsewhere in this catalog for currently-unwired fields.

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/locations/global/endpointPolicies/{{name}}` | Operational reference |
| `name` | Echoes `var.name` | Operational reference |

No `self_link` row — confirmed absent from this resource's schema.

---

## 📚 Example Library

<details><summary><strong>1 · SIDECAR_PROXY with Google's own "Empty Match" pattern</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-catchall-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }
}
```

> ℹ️ `metadata_labels` omitted entirely with `MATCH_ANY` is Google's own documented pattern for
> "match every endpoint unconditionally" — not a mistake. Distinct from the mismatched-label risk
> covered below.

</details>

<details><summary><strong>2 · MATCH_ALL with multiple metadata_labels</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-labeled-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ALL"
      metadata_labels = [
        { label_name = "app", label_value = "payments" },
        { label_name = "env", label_value = "prod" },
      ]
    }
  }
}
```

> ⚠️ If these `label_name`/`label_value` pairs don't correspond to any real xDS Node Metadata a
> live workload actually presents, this plans and applies cleanly while enforcing nothing.

</details>

<details><summary><strong>3 · GRPC_SERVER type policy</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-grpc-endpoint-policy"
  type = "GRPC_SERVER"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }
}
```

</details>

<details><summary><strong>4 · Restrict to specific ports</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-port-scoped-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }

  traffic_port_selector = {
    ports = ["8080", "8443"]
  }
}
```

</details>

<details><summary><strong>5 · server_tls_policy only (no client_tls_policy)</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-server-only-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }

  server_tls_policy = module.server_tls_policy.id
}
```

> ⚠️ This wires inbound-terminating mTLS only — outbound (proxy-to-endpoint) authentication is
> unset, a one-directional mTLS posture. Wire `client_tls_policy` too for full mutual coverage.

</details>

<details><summary><strong>6 · Full policy — authorization + server + client TLS</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-full-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ALL"
      metadata_labels = [
        { label_name = "app", label_value = "payments" },
      ]
    }
  }

  authorization_policy = module.authz_policy.id
  server_tls_policy    = module.server_tls_policy.id
  client_tls_policy    = module.client_tls_policy.id
}
```

</details>

<details><summary><strong>7 · Description</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name        = "casey-documented-endpoint-policy"
  type        = "SIDECAR_PROXY"
  description = "Endpoint policy for payments sidecar mesh"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }
}
```

</details>

<details><summary><strong>8 · Labels</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-labeled-tags-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }

  labels = {
    environment = "prod"
  }
}
```

</details>

<details><summary><strong>9 · deletion_policy = "DELETE" opt-out</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name            = "casey-scratch-endpoint-policy"
  type            = "SIDECAR_PROXY"
  deletion_policy = "DELETE"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }
}
```

> ⚠️ The house default is `"PREVENT"` — an accidentally destroyed endpoint policy silently reverts
> matched endpoints to unpoliced traffic handling.

</details>

<details><summary><strong>10 · Empty ports list (all ports selected)</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-allports-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }

  traffic_port_selector = {
    ports = []
  }
}
```

> ℹ️ An empty `ports` list is itself a legitimate, documented value meaning "all ports selected" —
> not equivalent to omitting `traffic_port_selector` entirely, though both apply the config to all
> ports in practice.

</details>

<details><summary><strong>11 · 🔒 No mTLS enforced (secure-by-default gap, made explicit)</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-no-mtls-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }

  # server_tls_policy and client_tls_policy both left null (the default) — no mTLS enforcement is
  # applied to endpoints matched by this policy. This is a silent, cleanly-applying gap.
}
```

> 🔒 There is no resource-level "require mTLS" flag to default to a safer value here — leaving
> both TLS policy variables `null` is the module's honest reflection of the underlying resource's
> own schema. Always wire `server_tls_policy` explicitly for sensitive traffic.

</details>

<details><summary><strong>12 · Custom timeouts</strong></summary>

```hcl
module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-timeout-endpoint-policy"
  type = "SIDECAR_PROXY"

  timeouts = {
    create = "15m"
    delete = "15m"
  }

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ANY"
    }
  }
}
```

</details>

<details><summary><strong>13 · 🏗️ End-to-end composition</strong></summary>

This is the one module in this batch where the end-to-end composition is a REAL, already-shippable
wiring — all three consumed sibling modules already exist in this catalog.

```hcl
module "authz_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-security-authz-policy.git?ref=v1.0.0"

  name = "casey-prod-authz-policy"
  #... action, rules, etc.
}

module "server_tls_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-server-tls-policy.git?ref=v1.0.0"

  name = "casey-prod-server-tls-policy"
  #... server_certificate, mtls_policy, etc.
}

module "client_tls_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-client-tls-policy.git?ref=v1.0.0"

  name = "casey-prod-client-tls-policy"
  #... client_certificate, server_validation_ca, etc.
}

module "endpoint_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-network-services-endpoint-policy.git?ref=v1.0.0"

  name = "casey-prod-endpoint-policy"
  type = "SIDECAR_PROXY"

  endpoint_matcher = {
    metadata_label_matcher = {
      metadata_label_match_criteria = "MATCH_ALL"
      metadata_labels = [
        { label_name = "app", label_value = "payments" },
      ]
    }
  }

  authorization_policy = module.authz_policy.id
  server_tls_policy    = module.server_tls_policy.id
  client_tls_policy    = module.client_tls_policy.id
}
```

</details>

---

## 📥 Inputs

| Variable | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — (required) | Force-new; part of the resource's own `id` |
| `type` | `string` | — (required) | Closed enum: `SIDECAR_PROXY`, `GRPC_SERVER` |
| `endpoint_matcher` | `object({...})` | — (required) | `metadata_label_matcher` — see full schema |
| `authorization_policy` | `string` | `null` | Consumes `terraform-google-network-security-authz-policy`'s `id` |
| `server_tls_policy` | `string` | `null` | Consumes `terraform-google-server-tls-policy`'s `id` |
| `client_tls_policy` | `string` | `null` | Consumes `terraform-google-client-tls-policy`'s `id` |
| `traffic_port_selector` | `object({ ports })` | `null` | Two levels of optionality — see Architecture Notes |
| `description` | `string` | `null` | 1024-char server-side ceiling |
| `deletion_policy` | `string` | `"PREVENT"` | Closed enum; house extension over provider default |
| `labels` | `map(string)` | `{}` | GCP label format validated |
| `timeouts` | `object({...})` | `null` | create/update/delete, all default 30 minutes |

<details><summary><strong>Full <code>endpoint_matcher</code> object schema</strong></summary>

See `variables.tf` for the complete `metadata_label_matcher` (`metadata_label_match_criteria`,
`metadata_labels`) nested schema.

</details>

---

## 🧾 Outputs

| Output | Description |
|---|---|
| `id` | `projects/{{project}}/locations/global/endpointPolicies/{{name}}` |
| `name` | Echoes `var.name` |

No `self_link` — confirmed absent from this resource's schema.

---

## 🧠 Architecture Notes

- **No `self_link` attribute** on this resource — confirmed absent.
- **mTLS strictness lives on the referenced ServerTlsPolicy, not here.** This resource's own
 schema has no STRICT/PERMISSIVE mode field; its contribution is purely referential.
- **Two distinct `metadata_labels` empty-match scenarios**: (1) Google's own "Empty Match" pattern
 (`MATCH_ANY`, no `metadata_labels`) intentionally matches every endpoint; (2) non-empty but
 mismatched `label_name`/`label_value` pairs plan/apply cleanly while matching zero real
 endpoints. These are not the same failure mode — do not conflate them.
- **Three confirmed real consumer relationships** (`authorization_policy`, `server_tls_policy`,
 `client_tls_policy`) — none named in this module's original authoring brief.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Accidental destroy of a live traffic-security resource | `deletion_policy = "PREVENT"` (house extension over the provider's native `"DELETE"` default) | Caller sets `"DELETE"` explicitly for genuinely disposable/scratch policies |
| mTLS enforcement | `server_tls_policy`/`client_tls_policy` default to `null` — meaning NO mTLS enforcement is applied | Caller wires `server_tls_policy` (and `client_tls_policy` for full mutual coverage) explicitly — there is no resource-level "require mTLS" flag on this resource itself to default to a safer value |

---

## 🚀 Runbook

```powershell
cd terraform-google-network-services-endpoint-policy
terraform init -backend=false
terraform validate
terraform fmt -check
```

---

## 🧪 Testing

`validate`/`fmt` confirm the `endpoint_matcher`/`metadata_label_matcher` shape is well-formed. They
can never prove the matcher actually matches any real, live xDS-emitting endpoint — a matcher with
correctly-typed but semantically wrong `label_name`/`label_value` pairs plans and applies cleanly
while enforcing nothing, the real risk distinct from Google's own intentional empty-match pattern.

---

## 💬 Example Output

```
$ terraform output
id = "projects/casey-prod/locations/global/endpointPolicies/casey-prod-endpoint-policy"
name = "casey-prod-endpoint-policy"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Policy plans/applies cleanly but appears to enforce nothing on any real endpoint | `metadata_labels` `label_name`/`label_value` pairs do not match any xDS Node Metadata the live sidecar/gRPC-server workloads actually present (typo, or workload missing the expected metadata annotation) — Terraform cannot validate this against live xDS state at plan time | Confirm the exact metadata labels a live sidecar proxy presents (via the mesh's own control-plane/xDS debug endpoint) against this policy's configured `metadata_labels` — this is not a Terraform configuration bug |
| mTLS is not actually enforced despite `server_tls_policy` being set | `server_tls_policy`'s own `allow_open`/`mtls_policy` fields (on the referenced `terraform-google-server-tls-policy` resource) control strictness — this resource only wires the reference, it does not itself enforce a strictness level | Check the referenced ServerTlsPolicy's own configuration, not this module's |
| Destroy fails / requires two-step apply | `deletion_policy = "PREVENT"` (the default) | Set `deletion_policy = "DELETE"` explicitly, `apply`, then destroy |

---

## 🔗 Related Docs

- [`google_network_services_endpoint_policy` provider docs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_services_endpoint_policy)
- `terraform-google-network-security-authz-policy`, `terraform-google-server-tls-policy`, `terraform-google-client-tls-policy`
- This module's `SCOPE.md`
