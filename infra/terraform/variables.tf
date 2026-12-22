variable "tenancy_ocid" {
  type = string
}

variable "compartment_id" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "node_image_id" {
  type = string
}

variable "db_secret_id" {
  type = string
}

variable "db_secret_version" {
  type = string
}

variable "email_alerta" {
  type = string
}

variable "ambiente" {
  type    = string
  default = "dev"
}

variable "regiao" {
  type    = string
  default = "sa-saopaulo-1"
}

variable "orcamento_mensal" {
  type    = number
  default = 1000
}

variable "db_shape" {
  description = "Confirme os shapes aceitos na regiao antes de aplicar"
  type        = string
  default     = "VM.Standard.E5.Flex"
}
