
variable "service_name" {
  description = "The name of the Cloud Run v2 service."
  type        = string
  validation {
    condition     = length(var.service_name) > 0 && length(var.service_name) < 64
    error_message = "The service name must be between 1 and 63 characters."
  }
}

variable "location" {
  description = "The location of the Cloud Run v2 service."
  type        = string
  validation {
    condition     = var.location != ""
    error_message = "The location must be specified."
  }
}

variable "project_id" {
  description = "The project ID to deploy the service to."
  type        = string
  default     = null
}

variable "encryption_kms_key" {
  description = "The ARN of the KMS key to use for encryption."
  type        = string
  default     = null
}

variable "launch_stage" {
  description = "The launch stage of the Cloud Run v2 service."
  type        = string
  default     = "BETA"
  validation {
    condition     = contains(["GA", "BETA", "ALPHA", "EARLY_ACCESS", "PRELAUNCH"], var.launch_stage)
    error_message = "The launch stage must be one of GA, BETA, ALPHA, EARLY_ACCESS, PRELAUNCH."
  }
}

variable "ingress" {
  description = "Ingress traffic configuration for the Cloud Run v2 service."
  type        = string
  default     = "INGRESS_TRAFFIC_ALL"
  validation {
    condition     = contains(["INGRESS_TRAFFIC_ALL", "INGRESS_TRAFFIC_INTERNAL_ONLY", "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"], var.ingress)
    error_message = "The ingress must be one of INGRESS_TRAFFIC_ALL, INGRESS_TRAFFIC_INTERNAL_ONLY, INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER."
  }
}

variable "traffic" {
  description = "Traffic splitting configuration for the Cloud Run v2 service."
  type = list(object({
    type     = string
    revision = string
    percent  = number
    tag      = string
  }))
  default = [{
    type     = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
    revision = ""
    percent  = 100
    tag      = ""
  }]
  validation {
    condition     = sum([for t in var.traffic : t.percent]) == 100
    error_message = "The sum of traffic percentages must be 100."
  }
}

variable "containers" {
  description = "A list of container configurations for the Cloud Run v2 service."
  type = list(object({
    name    = string
    image   = string
    command = optional(list(string))
    args    = optional(list(string))
    env = optional(list(object({
      name  = string
      value = optional(string)
      value_from = optional(object({
        secret_key_ref = object({
          secret  = string
          version = string
        })
      }))
    })))
    resources = optional(object({
      limits = optional(object({
        cpu    = optional(string)
        memory = optional(string)
      }))
      cpu_idle = optional(bool)
    }))
    ports = optional(list(object({
      name           = string
      container_port = number
    })))
    volume_mounts = optional(list(object({
      name       = string
      mount_path = string
    })))
    liveness_probe = optional(object({
      probe_type = optional(object({
        http_get = optional(object({
          path = string
          port = number
        }))
        tcp_socket = optional(object({
          port = number
        }))
      }))
      initial_delay_seconds = optional(number)
      timeout_seconds       = optional(number)
      period_seconds        = optional(number)
      failure_threshold     = optional(number)
    }))
    startup_probe = optional(object({
      probe_type = optional(object({
        http_get = optional(object({
          path = string
          port = number
        }))
        tcp_socket = optional(object({
          port = number
        }))
      }))
      initial_delay_seconds = optional(number)
      timeout_seconds       = optional(number)
      period_seconds        = optional(number)
      failure_threshold     = optional(number)
    }))
  }))
  validation {
    condition     = length(var.containers) > 0
    error_message = "At least one container must be specified."
  }
  validation {
    condition = alltrue([
      for c in var.containers : c.image != ""
    ])
    error_message = "Each container must have an image specified."
  }
}

variable "volumes" {
  description = "A list of volume configurations for the Cloud Run v2 service."
  type = list(object({
    name = string
    secret = object({
      secret       = string
      default_mode = optional(number)
      items = optional(list(object({
        version = string
        path    = string
      })))
    })
  }))
  default = []
}

variable "service_account" {
  description = "The email address of the IAM service account associated with the revision of the service."
  type        = string
  default     = null
}

variable "execution_environment" {
  description = "The execution environment for the revision."
  type        = string
  default     = "EXECUTION_ENVIRONMENT_GEN2"
  validation {
    condition     = contains(["EXECUTION_ENVIRONMENT_GEN1", "EXECUTION_ENVIRONMENT_GEN2"], var.execution_environment)
    error_message = "The execution environment must be one of EXECUTION_ENVIRONMENT_GEN1, EXECUTION_ENVIRONMENT_GEN2."
  }
}

variable "scaling" {
  description = "Scaling configuration for the revision."
  type = object({
    min_instance_count = number
    max_instance_count = number
  })
  default = null
  validation {
    condition = (
      var.scaling == null ||
      (var.scaling.min_instance_count >= 0 &&
        var.scaling.max_instance_count > 0 &&
      var.scaling.min_instance_count <= var.scaling.max_instance_count)
    )
    error_message = "The min_instance_count must be greater than or equal to 0, max_instance_count must be greater than 0 and min_instance_count must be less than or equal to max_instance_count."
  }
}

variable "vpc_access" {
  description = "VPC Access configuration for the revision."
  type = object({
    connector = string
    egress    = string
  })
  default = null
  validation {
    condition = (
      var.vpc_access == null ||
      contains(["ALL_TRAFFIC", "PRIVATE_RANGES_ONLY"], var.vpc_access.egress)
    )
    error_message = "The egress must be one of ALL_TRAFFIC, PRIVATE_RANGES_ONLY."
  }
}

variable "timeout" {
  description = "Timeout for the revision."
  type        = string
  default     = "60s"
}

variable "labels" {
  description = "A map of labels to apply to the service."
  type        = map(string)
  default     = {}
}

variable "annotations" {
  description = "A map of annotations to apply to the service."
  type        = map(string)
  default     = {}
}
