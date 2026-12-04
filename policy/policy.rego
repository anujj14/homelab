package main

allowed_latest_images := {
  "searxng/searxng:latest",
  "ghcr.io/gethomepage/homepage:latest",
  "glanceapp/glance:latest",
}

# SearXNG's upstream image starts as root (uid=0) to fix permissions and drops
# privileges internally via su-exec; capabilities are restricted to CHOWN/SETGID/SETUID.
allowed_root_deployments := {
  "searxng/searxng",
}

drops_all(container) if {
  container.securityContext.capabilities.drop[_] == "ALL"
}

deny contains msg if {
  input.kind == "Deployment"
  id := sprintf("%s/%s", [input.metadata.namespace, input.metadata.name])
  not id in allowed_root_deployments
  not input.spec.template.spec.securityContext.runAsNonRoot == true
  msg := sprintf("%s: Deployment must set spec.template.spec.securityContext.runAsNonRoot: true", [id])
}

deny contains msg if {
  input.kind == "Deployment"
  not input.spec.template.spec.securityContext.seccompProfile.type == "RuntimeDefault"
  msg := sprintf("%s/%s: Deployment must set seccompProfile.type RuntimeDefault", [input.metadata.namespace, input.metadata.name])
}

deny contains msg if {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  not drops_all(container)
  msg := sprintf("%s/%s: container '%s' must drop ALL capabilities", [input.metadata.namespace, input.metadata.name, container.name])
}

deny contains msg if {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  endswith(container.image, ":latest")
  not container.image in allowed_latest_images
  msg := sprintf("%s/%s: image '%s' uses :latest — pin a tag or extend allowed_latest_images in policy/policy.rego", [input.metadata.namespace, input.metadata.name, container.image])
}
