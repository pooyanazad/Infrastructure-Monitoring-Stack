mock_provider "kubernetes" {}
mock_provider "helm" {}

run "default_alerting" {
  command = plan

  assert {
    condition = (
      yamldecode(helm_release.prometheus.values[0]).serverFiles["alerting_rules.yml"] ==
      yamldecode(file("prometheus-rules.yml"))
    )
    error_message = "Prometheus must load the repository's alerting rules."
  }

  assert {
    condition = (
      one(yamldecode(helm_release.prometheus.values[0]).alertmanager.extraSecretMounts).secretName == kubernetes_secret.alertmanager_config.metadata[0].name &&
      one(yamldecode(helm_release.prometheus.values[0]).alertmanager.extraSecretMounts).mountPath == "/etc/alertmanager" &&
      length(yamldecode(kubernetes_secret.alertmanager_config.data["alertmanager.yml"]).receivers[0].slack_configs) == 0
    )
    error_message = "Mount only the configuration Secret and leave Slack disabled by default."
  }
}

run "external_webhook" {
  command = plan

  variables {
    slack_webhook_secret = "alerts-slack"
  }

  assert {
    condition = (
      yamldecode(helm_release.prometheus.values[0]).alertmanager.extraSecretMounts[1].secretName == var.slack_webhook_secret &&
      yamldecode(helm_release.prometheus.values[0]).alertmanager.extraSecretMounts[1].mountPath == "/etc/alertmanager-slack" &&
      yamldecode(kubernetes_secret.alertmanager_config.data["alertmanager.yml"]).receivers[0].slack_configs[0].api_url_file == "/etc/alertmanager-slack/webhook"
    )
    error_message = "Slack should read its webhook from the mounted external Secret."
  }
}
