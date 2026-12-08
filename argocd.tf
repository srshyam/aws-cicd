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

  values = [yamlencode({
    notifications = {
      enabled = true
      secret = {
        create = false # Managed by External Secrets Operator (GithubAccessToken)
      }
      notifiers = {
        "service.webhook.github-dispatch" = yamlencode({
          url = "https://api.github.com/repos/srshyam/aws-eks-gitops/dispatches"
          headers = [
            { name = "Accept", value = "application/vnd.github+json" },
            { name = "Authorization", value = "Bearer $github-token" },
            { name = "X-GitHub-Api-Version", value = "2022-11-28" },
            { name = "Content-Type", value = "application/json" }
          ]
        })
      }
      templates = {
        "template.dev-verified" = <<-EOT
          webhook:
            github-dispatch:
              method: POST
              body: |
                {
                  "event_type": "dev-healthy",
                  "client_payload": {
                    "app": "{{ .app.metadata.name }}",
                    "revision": "{{ index .app.status.operationState.syncResult.revisions 0 }}"
                  }
                }
        EOT
      }
      triggers = {
        "trigger.on-dev-healthy" = <<-EOT
          - when: app.metadata.name == 'petclinic-dev' and app.status.operationState != nil and app.status.operationState.phase in ['Succeeded'] and app.status.health.status == 'Healthy' and app.status.sync.status == 'Synced'
            oncePer: app.status.operationState.finishedAt
            send: [dev-verified]
        EOT
      }
    }
  })]
}

resource "helm_release" "argocd_bootstrap" {
  name       = "argocd-bootstrap"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version

  values = [yamlencode({
    applications = {
      bootstrap = {
        namespace  = "argocd"
        project    = "default"
        finalizers = ["resources-finalizer.argocd.argoproj.io"]
        source = {
          repoURL        = var.gitops_repo_url
          targetRevision = var.gitops_revision
          path           = "clusters/${var.cluster_name}" # Resolves to clusters/petclinic-eks
          directory      = { recurse = true }
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "argocd"
        }
        syncPolicy = {
          automated = {
            prune    = true
            selfHeal = true
          }
        }
      }
    }
  })]

  depends_on = [
    helm_release.argocd,
    helm_release.external_secrets,
    aws_eks_pod_identity_association.external_secrets_association,
    helm_release.aws_load_balancer_controller,
    helm_release.external_dns
  ]
}