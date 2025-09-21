locals {
  # Map Terraform-style inputs to the values gcloud expects for certain annotations.
  ingress_map = {
    "INGRESS_TRAFFIC_ALL"                    = "all"
    "INGRESS_TRAFFIC_INTERNAL_ONLY"          = "internal"
    "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER" = "internal-and-cloud-load-balancing"
  }
  exec_env_map = {
    "EXECUTION_ENVIRONMENT_GEN1" = "gen1"
    "EXECUTION_ENVIRONMENT_GEN2" = "gen2"
  }
  vpc_egress_map = {
    "ALL_TRAFFIC"         = "all-traffic"
    "PRIVATE_RANGES_ONLY" = "private-ranges-only"
  }

  # gcloud expects certain annotations for ingress, scaling, vpc, etc.
  service_annotations = merge(
    var.annotations,
    {
      "run.googleapis.com/ingress" = lookup(local.ingress_map, var.ingress, null)
    }
  )

  revision_annotations = {
    "run.googleapis.com/execution-environment" = lookup(local.exec_env_map, var.execution_environment, null),
    "run.googleapis.com/vpc-access-connector"  = try(var.vpc_access.connector, null),
    "run.googleapis.com/vpc-access-egress"     = try(lookup(local.vpc_egress_map, var.vpc_access.egress), null),
    "autoscaling.knative.dev/minScale"         = try(tostring(var.scaling.min_instance_count), null),
    "autoscaling.knative.dev/maxScale"         = try(tostring(var.scaling.max_instance_count), null),
    "run.googleapis.com/encryption-key"        = try(var.encryption_kms_key, null)
  }

  # The Knative spec expects env vars as a list of {name, value} objects, not a map.
  # It also expects containerPort (camelCase) instead of container_port (snake_case).
  clean_containers = [for c in var.containers : {
    name    = c.name
    image   = c.image
    command = try(c.command, null)
    args    = try(c.args, null)
    env = [for e in coalesce(c.env, []) : {
      name  = e.name
      value = try(e.value, null)
      valueFrom = e.value_from != null ? {
        secretKeyRef = {
          name = e.value_from.secret_key_ref.secret
          key  = e.value_from.secret_key_ref.version
        }
      } : null
    }]
    resources = try(c.resources, null)
    ports = [for p in coalesce(c.ports, []) : {
      name          = p.name,
      containerPort = p.container_port
    }]
    volumeMounts = [for vm in coalesce(c.volume_mounts, []) : {
      name      = vm.name
      mountPath = vm.mount_path
    }]
    livenessProbe = c.liveness_probe == null ? null : {
      initialDelaySeconds = try(c.liveness_probe.initial_delay_seconds, null)
      timeoutSeconds      = try(c.liveness_probe.timeout_seconds, null)
      periodSeconds       = try(c.liveness_probe.period_seconds, null)
      failureThreshold    = try(c.liveness_probe.failure_threshold, null)
      httpGet = try(c.liveness_probe.probe_type.http_get, null) == null ? null : {
        path = c.liveness_probe.probe_type.http_get.path
        port = c.liveness_probe.probe_type.http_get.port
      }
      tcpSocket = try(c.liveness_probe.probe_type.tcp_socket, null) == null ? null : {
        port = c.liveness_probe.probe_type.tcp_socket.port
      }
    }
    startupProbe = c.startup_probe == null ? null : {
      initialDelaySeconds = try(c.startup_probe.initial_delay_seconds, null)
      timeoutSeconds      = try(c.startup_probe.timeout_seconds, null)
      periodSeconds       = try(c.startup_probe.period_seconds, null)
      failureThreshold    = try(c.startup_probe.failure_threshold, null)
      httpGet = try(c.startup_probe.probe_type.http_get, null) == null ? null : {
        path = c.startup_probe.probe_type.http_get.path
        port = c.startup_probe.probe_type.http_get.port
      }
      tcpSocket = try(c.startup_probe.probe_type.tcp_socket, null) == null ? null : {
        port = c.startup_probe.probe_type.tcp_socket.port
      }
    }
  }]

  service_manifest = {
    apiVersion = "serving.knative.dev/v1"
    kind       = "Service"
    metadata = {
      name        = var.service_name
      namespace   = var.project_id
      labels      = var.labels
      annotations = { for k, v in local.service_annotations : k => v if v != null }
    }
    spec = {
      template = {
        metadata = {
          annotations = { for k, v in local.revision_annotations : k => v if v != null }
        }
        spec = {
          serviceAccountName = var.service_account
          timeoutSeconds     = tonumber(trimsuffix(var.timeout, "s"))
          containers         = local.clean_containers
          volumes = [for v in var.volumes : {
            name = v.name
            secret = v.secret == null ? null : {
              secretName  = v.secret.secret
              defaultMode = try(v.secret.default_mode, null)
              items = [for i in coalesce(v.secret.items, []) : {
                key  = i.version
                path = i.path
              }]
            }
          }]
        }
      }
      traffic = [for t in var.traffic : {
        percent        = t.percent
        tag            = try(t.tag, null)
        revisionName   = t.revision != "" ? t.revision : null
        latestRevision = t.type == "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST" ? true : null
      }]
    }
  }
}
