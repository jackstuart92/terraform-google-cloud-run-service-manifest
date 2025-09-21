output "service_manifest_yaml" {
  description = "The Cloud Run v2 service manifest in YAML format."
  value       = yamlencode(local.service_manifest)
}
