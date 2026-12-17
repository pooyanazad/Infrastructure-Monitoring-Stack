variable "kubeconfig_path" {
  description = "Path to the kubeconfig for the target cluster."
  type        = string
  default     = "~/.kube/config"
}

provider "kubernetes" {
  config_path = pathexpand(var.kubeconfig_path)
}

provider "helm" {
  kubernetes = {
    config_path = pathexpand(var.kubeconfig_path)
  }
}

resource "kubernetes_namespace" "monitoring" {
  metadata {
    name = "monitoring"
  }
}

resource "kubernetes_secret" "alertmanager_config" {
  metadata {
    name      = local.alertmanager_secret
    namespace = kubernetes_namespace.monitoring.metadata[0].name
  }

  data = {
    "alertmanager.yml" = local.alertmanager_yaml
  }
}

resource "helm_release" "prometheus" {
  name       = "prometheus"
  repository = local.prometheus_repo
  chart      = "prometheus"
  version    = local.chart_versions.prometheus
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  values     = [yamlencode(local.prometheus_values)]

  depends_on = [kubernetes_secret.alertmanager_config]
}

resource "helm_release" "grafana" {
  name       = "grafana"
  repository = "https://grafana-community.github.io/helm-charts"
  chart      = "grafana"
  version    = local.chart_versions.grafana
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  values     = [file("${path.module}/grafana-dashboards.yaml"), yamlencode(local.grafana_values)]
}

resource "helm_release" "node_exporter" {
  name       = "node-exporter"
  repository = local.prometheus_repo
  chart      = "prometheus-node-exporter"
  version    = local.chart_versions.node_exporter
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
}

resource "helm_release" "kube_state_metrics" {
  name       = "kube-state-metrics"
  repository = local.prometheus_repo
  chart      = "kube-state-metrics"
  version    = local.chart_versions.kube_state_metrics
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
}

resource "helm_release" "aws_cloudwatch_exporter" {
  name       = "cloudwatch-exporter"
  repository = local.prometheus_repo
  chart      = "prometheus-cloudwatch-exporter"
  version    = local.chart_versions.cloudwatch_exporter
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  values     = [yamlencode(local.cloudwatch_values)]
}
