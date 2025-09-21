# Multi-Container Cloud Run Service Example

This example deploys a Cloud Run service with a main proxy container and a sidecar.

## Manifest Generation and Deployment

1.  **Initialize Terraform:**
    ```bash
    terraform init
    ```

2.  **Generate the Manifest:**
    This command will generate a `generated-service-manifest.yaml` file in the current directory. It does not require authentication with Google Cloud.
    ```bash
    terraform apply -var="project_id=your-gcp-project-id"
    ```

3.  **Deploy the manifest using gcloud:**
    This step requires you to be authenticated with `gcloud`.
    ```bash
    gcloud run services replace generated-service-manifest.yaml --region=us-central1
    ```
