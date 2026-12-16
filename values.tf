locals {
  prometheus_repo = "https://prometheus-community.github.io/helm-charts"
  chart_versions = {
    prometheus          = "31.3.1"
    grafana             = "15.1.0"
    node_exporter       = "6.0.1"
    kube_state_metrics  = "9.2.0"
    cloudwatch_exporter = "0.29.0"
  }

  alertmanager_secret = "alertmanager-config"
  alertmanager_yaml   = file("${path.module}/alertmanager.yml")

  prometheus_values = {
    server = {
      persistentVolume = { enabled = true, size = "8Gi" }
      retention        = "7d"
    }
    serverFiles = {
      "alerting_rules.yml" = yamldecode(file("${path.module}/prometheus-rules.yml"))
    }
    # Keep the existing standalone releases as the only owners of these exporters.
    "prometheus-node-exporter" = { enabled = false }
    "kube-state-metrics"       = { enabled = false }

    alertmanager = {
      enabled     = true
      persistence = { enabled = true, size = "2Gi" }
      # Mount the Terraform-managed Secret at the chart's default config path.
      config          = { enabled = false }
      configmapReload = { enabled = false }
      podAnnotations  = { "checksum/alertmanager-config" = sha256(local.alertmanager_yaml) }
      extraSecretMounts = [{
        name       = "alertmanager-config"
        secretName = local.alertmanager_secret
        mountPath  = "/etc/alertmanager"
        readOnly   = true
      }]
    }
  }

  grafana_values = {
    adminPassword = "admin"
    persistence   = { enabled = true, size = "5Gi" }
    datasources = {
      "datasources.yaml" = {
        apiVersion = 1
        datasources = [{
          name      = "Prometheus"
          type      = "prometheus"
          url       = "http://prometheus-server"
          access    = "proxy"
          isDefault = true
        }]
      }
    }
  }

  cloudwatch_values = {
    config = file("${path.module}/cloudwatch-exporter-config.yml")
    service = {
      annotations = { "prometheus.io/scrape" = "true" }
    }
  }
}
