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
  service_name = "service-with-secrets-example"
  location     = "us-central1"

  containers = [
    {
      name  = "hello-world"
      image = "gcr.io/google-samples/hello-app:1.0"
      env = [
        {
          name  = "FOO"
          value = "bar"
        },
        {
          name  = "BAZ"
          value = "qux"
        }
      ]
      volume_mounts = [
        {
          name       = "my-secret-volume"
          mount_path = "/etc/secrets"
        }
      ]
    }
  ]

  volumes = [
    {
      name = "my-secret-volume"
      secret = {
        secret = "my-app-secret" # The name of your secret in Secret Manager
        items = [
          {
            version = "latest"
            path    = "api-key.txt"
          }
        ]
      }
    }
  ]
}

resource "local_file" "service_manifest" {
  content  = module.service.service_manifest_yaml
  filename = "${path.module}/generated-service-manifest.yaml"
}
