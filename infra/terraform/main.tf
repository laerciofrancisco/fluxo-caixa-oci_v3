terraform {
  required_version = ">= 1.6"
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}

provider "oci" {
  region = var.regiao
}

locals {
  nome = "fluxocaixa-${var.ambiente}"
  prod = var.ambiente == "prod"
  tags = { projeto = "fluxo-caixa", ambiente = var.ambiente }
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

data "oci_core_services" "todos" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_vcn" "vcn" {
  compartment_id = var.compartment_id
  display_name   = "vcn-${local.nome}"
  cidr_blocks    = ["10.30.0.0/16"]
  dns_label      = "fluxocaixa"
  freeform_tags  = local.tags
}

resource "oci_core_nat_gateway" "nat" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.vcn.id
}

resource "oci_core_service_gateway" "sgw" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.vcn.id
  services {
    service_id = data.oci_core_services.todos.services[0].id
  }
}

resource "oci_core_route_table" "privada" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.vcn.id
  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_nat_gateway.nat.id
  }
  route_rules {
    destination       = data.oci_core_services.todos.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.sgw.id
  }
}

# Somente laboratório: substitua por NSGs restritivas.
resource "oci_core_security_list" "interna" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.vcn.id
  ingress_security_rules {
    protocol = "all"
    source   = "10.30.0.0/16"
  }
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
}

resource "oci_core_subnet" "sub" {
  for_each = {
    api   = "10.30.1.0/28"
    nodes = "10.30.4.0/22"
    dados = "10.30.8.0/24"
  }
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.vcn.id
  display_name               = "snet-${each.key}"
  dns_label                  = each.key
  cidr_block                 = each.value
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.privada.id
  security_list_ids          = [oci_core_security_list.interna.id]
}

resource "oci_containerengine_cluster" "oke" {
  compartment_id     = var.compartment_id
  name               = "oke-${local.nome}"
  vcn_id             = oci_core_vcn.vcn.id
  kubernetes_version = var.kubernetes_version
  type               = "ENHANCED_CLUSTER"
  freeform_tags      = local.tags

  endpoint_config {
    is_public_ip_enabled = false
    subnet_id            = oci_core_subnet.sub["api"].id
  }

  cluster_pod_network_options {
    cni_type = "FLANNEL_OVERLAY"
  }
}

resource "oci_containerengine_node_pool" "app" {
  compartment_id     = var.compartment_id
  cluster_id         = oci_containerengine_cluster.oke.id
  name               = "app"
  kubernetes_version = var.kubernetes_version
  node_shape         = "VM.Standard.E5.Flex"

  node_shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  node_source_details {
    source_type = "IMAGE"
    image_id    = var.node_image_id
  }

  node_config_details {
    size = 3
    placement_configs {
      availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
      subnet_id           = oci_core_subnet.sub["nodes"].id
      fault_domains       = ["FAULT-DOMAIN-1", "FAULT-DOMAIN-2", "FAULT-DOMAIN-3"]
    }
  }
}

resource "oci_psql_db_system" "db" {
  compartment_id              = var.compartment_id
  display_name                = "psql-${local.nome}"
  db_version                  = "16"
  shape                       = var.db_shape
  instance_ocpu_count         = 2
  instance_memory_size_in_gbs = 32
  instance_count              = local.prod ? 2 : 1
  freeform_tags               = local.tags

  network_details {
    subnet_id = oci_core_subnet.sub["dados"].id
  }

  storage_details {
    system_type           = "OCI_OPTIMIZED_STORAGE"
    is_regionally_durable = false
    availability_domain   = data.oci_identity_availability_domains.ads.availability_domains[0].name
  }

  credentials {
    username = "fluxoadmin"
    password_details {
      password_type  = "VAULT_SECRET"
      secret_id      = var.db_secret_id
      secret_version = var.db_secret_version
    }
  }
}

resource "oci_redis_redis_cluster" "cache" {
  compartment_id     = var.compartment_id
  display_name       = "cache-${local.nome}"
  node_count         = local.prod ? 2 : 1
  node_memory_in_gbs = 2
  software_version   = "VALKEY_7_2"
  subnet_id          = oci_core_subnet.sub["dados"].id
  freeform_tags      = local.tags
}

resource "oci_queue_queue" "lancamentos" {
  compartment_id                   = var.compartment_id
  display_name                     = "queue-${local.nome}"
  dead_letter_queue_delivery_count = 10
  visibility_in_seconds            = 30
  retention_in_seconds             = 604800
  freeform_tags                    = local.tags
}

resource "oci_budget_budget" "orcamento" {
  compartment_id = var.tenancy_ocid
  display_name   = "budget-${local.nome}"
  amount         = var.orcamento_mensal
  reset_period   = "MONTHLY"
  target_type    = "COMPARTMENT"
  targets        = [var.compartment_id]
}

resource "oci_budget_alert_rule" "alerta" {
  for_each       = toset(["50", "80", "100"])
  budget_id      = oci_budget_budget.orcamento.id
  display_name   = "alerta-${each.value}"
  threshold      = tonumber(each.value)
  threshold_type = "PERCENTAGE"
  type           = "ACTUAL"
  recipients     = var.email_alerta
}

# Permite ao serviço de métricas apenas ler a fila e suas estatísticas.
resource "oci_identity_policy" "queue_metrics" {
  compartment_id = var.compartment_id
  name           = "policy-${local.nome}-queue-metrics"
  description    = "Workload Identity do queue-metrics"
  statements = [
    "Allow any-user to read queues in compartment id ${var.compartment_id} where all {request.principal.type = 'workload', request.principal.namespace = 'fluxo-caixa', request.principal.service_account = 'queue-metrics', request.principal.cluster_id = '${oci_containerengine_cluster.oke.id}'}"
  ]
}

output "queue_id" {
  value = oci_queue_queue.lancamentos.id
}

output "messages_endpoint" {
  value = oci_queue_queue.lancamentos.messages_endpoint
}
