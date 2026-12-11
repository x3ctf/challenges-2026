provider "helm" {
  kubernetes = {
    config_path = "/tmp/kubeconfig"
    host = "https://127.0.0.1:6443"
    insecure = true
  }
}

resource "helm_release" "kyverno" {
  name       = "kyverno"
  repository = "https://kyverno.github.io/kyverno/"
  chart      = "kyverno"
  namespace  = "kyverno"
  create_namespace = true
  wait = true
  values = [
    "${file("/manifests/values/kyverno.values.yaml")}"
  ]
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "7.7.11" 
  namespace  = "argocd"
  create_namespace = true
  wait = false
  values = [
    "${file("/manifests/values/argocd.values.yaml")}"
  ]
}

resource "helm_release" "traefik" {
  name       = "traefik"
  repository = "https://traefik.github.io/charts"
  chart      = "traefik"
  namespace  = "traefik"
  create_namespace = true
  wait = false
  values = [
    "${file("/manifests/values/traefik.values.yaml")}"
  ]
}
