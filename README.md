# Terraform Google Cloud Run Service Manifest Module

This Terraform module generates a YAML manifest for a Google Cloud Run v2 Service.

> **Note:** This module is a **manifest generator**. It does not create or manage the Cloud Run Service directly. The generated YAML manifest is intended to be used with a `gcloud` command, such as `gcloud run services replace <filename>`. This approach is useful for GitOps workflows or when you need to separate the configuration generation from the deployment process.

## Usage

Here is a basic example of how to use this module to generate a service manifest:

```terraform
module "my_service_manifest" {
  source = "app.terraform.io/<your-org>/cloud-run-service-manifest/google"
  version = "1.0.0"

  project_id   = "your-gcp-project-id"
  service_name = "my-awesome-service"
  location     = "us-central1"

  containers = [
    {
      name  = "main-container"
      image = "gcr.io/google-samples/hello-app:1.0"
    }
  ]
}

resource "local_file" "service_manifest" {
  content  = module.my_service_manifest.service_manifest_yaml
  filename = "${path.module}/generated-service-manifest.yaml"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `service_name` | The name of the Cloud Run v2 service. | `string` | n/a | yes |
| `location` | The location of the Cloud Run v2 service. | `string` | n/a | yes |
| `project_id` | The project ID to deploy the service to. | `string` | `null` | no |
| `containers` | A list of container configurations for the service. | `list(object)` | n/a | yes |
| `launch_stage` | The launch stage of the Cloud Run v2 service. | `string` | `"BETA"` | no |
| `ingress` | Ingress traffic configuration. | `string` | `"INGRESS_TRAFFIC_ALL"` | no |
| `traffic` | Traffic splitting configuration. | `list(object)` | `[{ type = "LATEST", percent = 100 }]` | no |
| `volumes` | A list of volume configurations for the service. | `list(object)` | `[]` | no |
| `service_account` | The email address of the IAM service account for the revision. | `string` | `null` | no |
| `execution_environment` | The execution environment for the revision. | `string` | `"EXECUTION_ENVIRONMENT_GEN2"` | no |
| `scaling` | Scaling configuration for the revision. | `object` | `null` | no |
| `vpc_access` | VPC Access configuration for the revision. | `object` | `null` | no |
| `timeout` | Timeout for the revision. | `string` | `"60s"` | no |
| `encryption_kms_key` | The ARN of the KMS key to use for encryption. | `string` | `null` | no |
| `labels` | A map of labels to apply to the service. | `map(string)` | `{}` | no |
| `annotations` | A map of annotations to apply to the service. | `map(string)` | `{}` | no |


## Outputs

| Name | Description |
|------|-------------|
| `service_manifest_yaml` | The Cloud Run v2 service manifest in YAML format. |
