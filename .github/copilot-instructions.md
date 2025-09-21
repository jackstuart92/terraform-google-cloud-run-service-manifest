# Welcome Contributor!

This document provides instructions on how to contribute to the `terraform-google-cloud-run-service-manifest` module. Please read this carefully to understand the architecture and testing patterns.

## Core Architecture: Manifest Generation

**This is the most important concept to understand.** This Terraform module does **not** create a Cloud Run service directly. Its only purpose is to generate a valid YAML manifest file based on the Knative v1 Service specification.

The intended workflow is a two-step process:
1.  A user runs `terraform apply`. This module generates a `generated-service-manifest.yaml` file.
2.  The user (or a CI/CD pipeline) then uses `gcloud run services replace generated-service-manifest.yaml` to deploy the service to Google Cloud.

This separation of concerns is intentional. It allows for GitOps-style workflows where the generated manifest is the source of truth that can be version-controlled and audited before being applied. **Do not add any resources that talk directly to the Google Cloud API (e.g., `google_cloud_run_v2_service`).**

## How to Add a New Example

Adding an example is the best way to showcase a new feature.

1.  **Create a New Directory:** Inside the `examples/` directory, create a new, descriptively named directory (e.g., `service-with-new-feature`). Use **hyphens**, not underscores.
2.  **Create `main.tf`:** Inside your new directory, create a `main.tf` file. It should contain:
    *   A `terraform` block with the `local` provider.
    *   A `project_id` input variable.
    *   A `module "service"` block that sources `../../`.
    *   A `resource "local_file"` block that saves the module's output to `generated-service-manifest.yaml`.
3.  **Configure the Module:** In the `module "service"` block, configure the inputs to demonstrate the feature you are adding. The `service_name` should be the same as your directory name, with `-example` appended (e.g., `service-with-new-feature-example`).
4.  **Add to Integration Tests:** This is a critical step. Open the `test.sh` script in the root of this module. Find the `case $EXAMPLE_NAME in` block. Add a new entry for your example directory name. Inside this block, add assertions using `gcloud run services describe ... --format=json | jq ...` to verify that the live, deployed service has the configuration you expect. Your new test must validate the specific feature your example is demonstrating.

## How to Add a New Feature to the Module

1.  **Add Input Variable:** Open `variables.tf` and add a new input variable for your feature. Be sure to include a clear description and a sensible default value if applicable.
2.  **Update Manifest Logic:** Open `locals.tf`. This is where the YAML manifest is constructed. Find the appropriate section (`metadata`, `spec.template.spec`, etc.) and add the logic to incorporate your new variable into the `service_manifest` local.
3.  **Create an Example:** Follow the steps above to create a new example that demonstrates your feature. This is not optional; every feature must have a corresponding example.
4.  **Update the README:** After your changes are working, you will need to regenerate the README to include the new input variables. Use a tool like `terraform-docs` to do this, or update the tables manually.

By following these instructions, you will ensure that new contributions are high-quality, well-tested, and consistent with the module's established architecture.
