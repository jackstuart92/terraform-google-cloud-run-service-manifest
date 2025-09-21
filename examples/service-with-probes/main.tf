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
  service_name = "service-with-probes-example"
  location     = "us-central1"

  containers = [
    {
      name  = "hello-world"
      image = "gcr.io/google-samples/hello-app:1.0"
      liveness_probe = {
        initial_delay_seconds = 3
        period_seconds        = 10
        timeout_seconds       = 2
        failure_threshold     = 3
        probe_type = {
          http_get = {
            path = "/"
            port = 8080
          }
        }
      }
      startup_probe = {
        initial_delay_seconds = 0
        period_seconds        = 10
        timeout_seconds       = 2
        failure_threshold     = 3
        probe_type = {
          http_get = {
            path = "/"
            port = 8080
          }
        }
      }
    }
  ]
}

resource "local_file" "manifest" {
  content  = module.service.service_manifest_yaml
  filename = "${path.module}/generated-service-manifest.yaml"
}
