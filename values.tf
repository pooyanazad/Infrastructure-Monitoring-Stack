variable "slack_webhook_secret" {
  description = "Existing Secret in monitoring with the Slack URL in key webhook. Null disables Slack notifications."
  type        = string
  default     = null
}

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
  alertmanager        = yamldecode(file("${path.module}/alertmanager.yml"))
  # Keep the receiver valid without requiring a webhook for a local installation.
  alertmanager_yaml = yamlencode(merge(local.alertmanager, {
    receivers = [for receiver in local.alertmanager.receivers : merge(receiver,
      receiver.name == "slack" && var.slack_webhook_secret == null ? { slack_configs = [] } : {}
    )]
  }))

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
      extraSecretMounts = concat([{
        name       = "alertmanager-config"
        secretName = local.alertmanager_secret
        mountPath  = "/etc/alertmanager"
        readOnly   = true
        }], var.slack_webhook_secret == null ? [] : [{
        name       = "slack-webhook"
        secretName = var.slack_webhook_secret
        mountPath  = "/etc/alertmanager-slack"
        readOnly   = true
      }])
    }
  }

  grafana_values = {
    persistence = { enabled = true, size = "5Gi" }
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
