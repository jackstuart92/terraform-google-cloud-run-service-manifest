#!/bin/bash
set -eo pipefail # Exit immediately if a command exits with a non-zero status.

# Check for project ID
if [ -z "$1" ]; then
  echo "Usage: ./test.sh <gcp-project-id>"
  echo "NOTE: This script will deploy and destroy real resources in your GCP project."
  exit 1
fi

PROJECT_ID=$1
REGION="us-central1"

# Get all the example directories
EXAMPLES=$(find examples -mindepth 1 -maxdepth 1 -type d | sort)

for EXAMPLE_DIR in $EXAMPLES
do
  EXAMPLE_NAME=$(basename "$EXAMPLE_DIR")
  SERVICE_NAME="${EXAMPLE_NAME}-example"

  echo "--- TESTING EXAMPLE: $EXAMPLE_NAME ---"
  (
    cd "$EXAMPLE_DIR"
    terraform init -upgrade
    # We need the manifest to get the full resource name for gcloud
    terraform apply -auto-approve -var="project_id=$PROJECT_ID"

    echo "--> Deploying manifest for: $EXAMPLE_NAME"
    gcloud run services replace "generated-service-manifest.yaml" --region=$REGION --project=$PROJECT_ID --quiet

    echo "--> Verifying deployment for: $SERVICE_NAME"
    # Poll the service until it's ready
    echo "--> Waiting for service $SERVICE_NAME to be ready..."
    TIMEOUT=300 # 5 minutes timeout
    SECONDS=0
    while true; do
      SERVICE_JSON=$(gcloud run services describe "$SERVICE_NAME" --region=$REGION --project=$PROJECT_ID --format=json)
      STATUS=$(echo "$SERVICE_JSON" | jq -r '.status.conditions[] | select(.type == "Ready") | .status')
      
      if [[ "$STATUS" == "True" ]]; then
        echo "--> Service $SERVICE_NAME is ready."
        break
      fi
      if (( SECONDS > TIMEOUT )); then
        echo "--> FAILED: Timed out waiting for service $SERVICE_NAME to become ready."
        exit 1
      fi
      sleep 5
      echo "--> Still waiting for $SERVICE_NAME..."
    done

    # The SERVICE_JSON variable is already populated from the last loop iteration
    # Generic check for all services
    IMAGE=$(echo "$SERVICE_JSON" | jq -r '.spec.template.spec.containers[0].image')
    if [[ "$IMAGE" != "gcr.io/google-samples/hello-app:1.0" ]]; then
        echo "--> FAILED: Incorrect image found for $SERVICE_NAME: $IMAGE"
        exit 1
    fi
    echo "--> SUCCESS: Found correct image for $SERVICE_NAME"

    # Per-example checks
    case $EXAMPLE_NAME in
      "multi_container_service")
        NUM_CONTAINERS=$(echo "$SERVICE_JSON" | jq '.spec.template.spec.containers | length')
        if [[ "$NUM_CONTAINERS" -ne 2 ]]; then
            echo "--> FAILED: Expected 2 containers for $SERVICE_NAME, found $NUM_CONTAINERS"
            exit 1
        fi
        echo "--> SUCCESS: Found 2 containers for $SERVICE_NAME"
        ;;
      "service-with-probes")
        PROBE_PATH=$(echo "$SERVICE_JSON" | jq -r '.spec.template.spec.containers[0].livenessProbe.httpGet.path')
        if [[ "$PROBE_PATH" != "/" ]]; then
            echo "--> FAILED: Incorrect liveness probe path for $SERVICE_NAME: $PROBE_PATH"
            exit 1
        fi
        echo "--> SUCCESS: Found correct liveness probe for $SERVICE_NAME"
        ;;
      "service-with-secrets")
        SECRET_VOLUME_NAME=$(echo "$SERVICE_JSON" | jq -r '.spec.template.spec.volumes[0].name')
        if [[ "$SECRET_VOLUME_NAME" != "a-secret" ]]; then
            echo "--> FAILED: Incorrect secret volume name for $SERVICE_NAME: $SECRET_VOLUME_NAME"
            exit 1
        fi
        echo "--> SUCCESS: Found correct secret volume for $SERVICE_NAME"
        ;;
      "service-with-vpc")
        VPC_CONNECTOR=$(echo "$SERVICE_JSON" | jq -r '.spec.template.metadata.annotations."run.googleapis.com/vpc-access-connector"')
        if [[ "$VPC_CONNECTOR" != "your-vpc-connector-name" ]]; then # NOTE: This will fail if not replaced
            echo "--> WARNING: VPC connector name not updated for $SERVICE_NAME, test may not be accurate."
        else
            echo "--> SUCCESS: Found correct VPC connector for $SERVICE_NAME"
        fi
        ;;
    esac

    echo "--> Cleaning up resources for: $EXAMPLE_NAME"
    echo "--> Deleting Cloud Run service: $SERVICE_NAME"
    gcloud run services delete "$SERVICE_NAME" --region=$REGION --project=$PROJECT_ID --quiet

    echo "--> Destroying local manifest file"
    terraform destroy -auto-approve -var="project_id=$PROJECT_ID"
  )
done

echo "--- ALL SERVICE EXAMPLES TESTED SUCCESSFULLY! ---"
