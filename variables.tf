variable "location" {
  description = "Regiao dos recursos Azure"
  type        = string
  default     = "brazilsouth"
}

variable "resource_group_name" {
  description = "Nome do Resource Group da aplicacao"
  type        = string
  default     = "rg-auladevops-001"
}

variable "tags" {
  description = "Tags dos recursos Azure"
  type        = map(string)

  default = {
    ambiente          = "desenvolvimento"
    projeto           = "AulaDevOps"
    integracaocontinua = "ativada"
    entregacontinua    = "ativada"
    gerenciamento     = "terraform"
  }
}
