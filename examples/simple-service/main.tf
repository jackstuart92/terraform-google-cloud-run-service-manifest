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
  service_name = "simple-service-example"
  location     = "us-central1"

  containers = [
    {
      name  = "hello-world"
      image = "gcr.io/google-samples/hello-app:1.0"
    }
  ]
}

resource "local_file" "service_manifest" {
  content  = module.service.service_manifest_yaml
  filename = "${path.module}/generated-service-manifest.yaml"
}
