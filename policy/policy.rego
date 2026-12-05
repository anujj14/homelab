package main

workload_kinds := {"Deployment", "StatefulSet", "DaemonSet", "Job"}

allowed_latest_images := {
  "searxng/searxng:latest",
  "ghcr.io/gethomepage/homepage:latest",
  "glanceapp/glance:latest",
}

# SearXNG's upstream image starts as root (uid=0) to fix permissions and drops
# privileges internally via su-exec; capabilities are restricted to CHOWN/SETGID/SETUID.
allowed_root_workloads := {
  "searxng/searxng",
}

allowed_searxng_caps := {"CHOWN", "SETGID", "SETUID"}

is_workload if {
  input.kind in workload_kinds
}

workload_id := sprintf("%s/%s", [
  object.get(input.metadata, "namespace", "default"),
  object.get(input.metadata, "name", "<unnamed>"),
])

pod_spec := input.spec.template.spec if {
  is_workload
}

all_containers contains c if {
  some c in pod_spec.containers
}

all_containers contains c if {
  some c in object.get(pod_spec, "initContainers", [])
}

drops_all(c) if {
  sc := object.get(c, "securityContext", {})
  caps := object.get(sc, "capabilities", {})
  "ALL" in object.get(caps, "drop", [])
}

allowed_added_cap(id, cap) if {
  id == "searxng/searxng"
  cap in allowed_searxng_caps
}

has_resources(c) if {
  res := object.get(c, "resources", {})
  req := object.get(res, "requests", {})
  lim := object.get(res, "limits", {})
  object.get(req, "cpu", "") != ""
  object.get(req, "memory", "") != ""
  object.get(lim, "memory", "") != ""
}

has_probes(c) if {
  object.get(c, "readinessProbe", null) != null
  object.get(c, "livenessProbe", null) != null
}

has_tag_or_digest(image) if {
  regex.match("(:[^/:@]+|@sha256:[0-9a-f]+)$", image)
}

deny contains msg if {
  is_workload
  not workload_id in allowed_root_workloads
  sc := object.get(pod_spec, "securityContext", {})
  object.get(sc, "runAsNonRoot", false) != true
  msg := sprintf("%s: %s must set spec.template.spec.securityContext.runAsNonRoot: true", [workload_id, input.kind])
}

deny contains msg if {
  is_workload
  not workload_id in allowed_root_workloads
  some c in all_containers
  sc := object.get(c, "securityContext", {})
  object.get(sc, "runAsNonRoot", true) == false
  msg := sprintf("%s: container '%s' must not set runAsNonRoot: false", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  sc := object.get(pod_spec, "securityContext", {})
  seccomp := object.get(sc, "seccompProfile", {})
  object.get(seccomp, "type", "") != "RuntimeDefault"
  msg := sprintf("%s: %s must set seccompProfile.type RuntimeDefault", [workload_id, input.kind])
}

deny contains msg if {
  is_workload
  some c in all_containers
  sc := object.get(c, "securityContext", {})
  object.get(sc, "privileged", false) == true
  msg := sprintf("%s: container '%s' must not run privileged", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  some c in all_containers
  sc := object.get(c, "securityContext", {})
  object.get(sc, "allowPrivilegeEscalation", true) != false
  msg := sprintf("%s: container '%s' must set allowPrivilegeEscalation: false", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  some c in all_containers
  not drops_all(c)
  msg := sprintf("%s: container '%s' must drop ALL capabilities", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  some c in all_containers
  sc := object.get(c, "securityContext", {})
  caps := object.get(sc, "capabilities", {})
  some cap in object.get(caps, "add", [])
  not allowed_added_cap(workload_id, cap)
  msg := sprintf("%s: container '%s' adds disallowed capability '%s'", [workload_id, c.name, cap])
}

deny contains msg if {
  is_workload
  some c in all_containers
  not has_resources(c)
  msg := sprintf("%s: container '%s' must set resources.requests.{cpu,memory} and resources.limits.memory", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  some c in pod_spec.containers
  not has_probes(c)
  msg := sprintf("%s: container '%s' must define readinessProbe and livenessProbe", [workload_id, c.name])
}

deny contains msg if {
  is_workload
  some c in all_containers
  not has_tag_or_digest(c.image)
  msg := sprintf("%s: container '%s' image '%s' must specify an explicit tag or digest", [workload_id, c.name, c.image])
}

deny contains msg if {
  is_workload
  some c in all_containers
  endswith(c.image, ":latest")
  not c.image in allowed_latest_images
  msg := sprintf("%s: image '%s' uses :latest — pin a tag or extend allowed_latest_images in policy/policy.rego", [workload_id, c.image])
}
