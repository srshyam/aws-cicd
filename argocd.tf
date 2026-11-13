resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "7.7.16"
  namespace        = "argocd"
  create_namespace = true
  atomic           = true
  cleanup_on_fail  = true

  # Wait for EKS nodes and ALB controller so Ingress/LoadBalancer resources work immediately
  depends_on = [
    module.eks,
    helm_release.aws_load_balancer_controller
  ]

  set = [
    {
      name  = "configs.params.server\\.insecure"
      value = "true" # Useful when terminating TLS at the AWS ALB
    }
  ]
}