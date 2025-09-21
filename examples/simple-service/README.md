# Simple Cloud Run Service Example

This example deploys a basic "hello-world" Cloud Run service.

## Deployment

1.  **Initialize Terraform:**
    ```bash
    terraform init
    ```

2.  **Apply the Terraform configuration:**
    This will create the Cloud Run service and generate a `generated-service-manifest.yaml` file.
    ```bash
    terraform apply
    ```

3.  **Deploy the manifest using gcloud:**
    ```bash
    gcloud run services replace generated-service-manifest.yaml --region=us-central1
    ```
