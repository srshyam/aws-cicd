# 1. Karpenter Infrastructure Module (IAM, SQS, Rules)
module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 21.0"

  cluster_name = module.eks.cluster_name

  node_iam_role_additional_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }
}


# 2. Karpenter Controller Helm Release
resource "helm_release" "karpenter" {
  name            = "karpenter"
  repository      = "oci://public.ecr.aws/karpenter"
  chart           = "karpenter"
  version         = "1.15.1"
  namespace       = "kube-system"
  cleanup_on_fail = true
  atomic          = true

  set = [
    {
      name  = "settings.clusterName"
      value = module.eks.cluster_name
    },
    {
      name  = "settings.clusterEndpoint"
      value = module.eks.cluster_endpoint
    },
    {
      name  = "settings.interruptionQueue"
      value = module.karpenter.queue_name
    },
    {
      name  = "serviceAccount.create"
      value = "true"
    },
    {
      name  = "serviceAccount.name"
      value = "karpenter"
    },
    {
      name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
      value = module.karpenter.iam_role_arn
    }
  ]

  # Waits for static nodes (petclinic_nodes) to be Ready so Karpenter pods can schedule
  depends_on = [
    module.eks,
    module.karpenter
  ]
}

# 3. EC2NodeClass (Infrastructure Blueprint)
resource "kubectl_manifest" "ec2_node_class" {
  server_side_apply = true
  yaml_body         = <<-EOT
    apiVersion: karpenter.k8s.aws/v1
    kind: EC2NodeClass
    metadata:
      name: default
    spec:
      amiFamily: AL2023
      role: "${module.karpenter.node_iam_role_name}"
      subnetSelectorTerms:
        - tags:
            "karpenter.sh/discovery": "${module.eks.cluster_name}"
      securityGroupSelectorTerms:
        - tags:
            "aws:eks:cluster-name": "${module.eks.cluster_name}"
      amiSelectorTerms:
        - alias: al2023@latest
  EOT

  # Waits for Karpenter CRDs and admission webhooks to be registered and running
  depends_on = [
    helm_release.karpenter,
  ]
}

# 4. NodePool (Scaling & Cost Limits)
resource "kubectl_manifest" "node_pool" {
  server_side_apply = true
  yaml_body         = <<-EOT
    apiVersion: karpenter.sh/v1
    kind: NodePool
    metadata:
      name: default
    spec:
      template:
        spec:
          expireAfter: 720h
          nodeClassRef:
            group: karpenter.k8s.aws
            kind: EC2NodeClass
            name: default
          requirements:
            - key: "karpenter.sh/capacity-type"
              operator: In
              values: ["on-demand"]
            - key: "kubernetes.io/arch"
              operator: In
              values: ["amd64"]
            - key: "node.kubernetes.io/instance-type"
              operator: In
              values: ["m7i-flex.large", "c7i-flex.large"]
      limits:
        cpu: "16"
        memory: 32Gi
      disruption:
        consolidationPolicy: WhenEmptyOrUnderutilized
        consolidateAfter: 30s
  EOT

  depends_on = [
    kubectl_manifest.ec2_node_class
  ]
}


resource "aws_security_group_rule" "karpenter_to_managed_nodes" {
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.node_security_group_id
  source_security_group_id = module.eks.cluster_primary_security_group_id
  description              = "Allow all pod traffic from Karpenter nodes to EKS managed nodes"
}

resource "aws_security_group_rule" "managed_nodes_to_karpenter" {
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.cluster_primary_security_group_id
  source_security_group_id = module.eks.node_security_group_id
  description              = "Allow all pod traffic from EKS managed nodes to Karpenter nodes"
}