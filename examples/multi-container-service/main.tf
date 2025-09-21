terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.1"
    }
  }
}

variable "project_id" {
  description = "The Google Cloud project ID to use in the manifest."
  type        = string
}

module "service" {
  source = "../../"

  project_id   = var.project_id
  service_name = "multi-container-service-example"
  location     = "us-central1"

  containers = [
    {
      name  = "proxy"
      image = "gcr.io/google-samples/hello-app:1.0"
      ports = [
        {
          name           = "http1"
          container_port = 8080
        }
      ]
    },
    {
      name  = "sidecar"
      image = "gcr.io/google-samples/hello-app:2.0"
      env = [
        {
          name  = "TARGET"
          value = "localhost:8080"
        }
      ]
    }
  ]

  labels = {
    "example" = "multi-container"
  }
}

resource "local_file" "manifest" {
  content  = module.service.service_manifest_yaml
  filename = "${path.module}/generated-service-manifest.yaml"
}
