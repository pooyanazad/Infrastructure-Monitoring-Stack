# Kubernetes Monitoring Stack

This repository contains a Terraform configuration to deploy a complete monitoring stack on Kubernetes in AWS, focused on the eu-north-1 region. The stack includes:

- Prometheus
- Grafana
- Node Exporter
- Kube State Metrics
- AWS CloudWatch Exporter
- Alertmanager

## Prerequisites

- AWS CLI configured with appropriate permissions
- Terraform 1.5 or later (below 2.0)
- kubectl installed and configured to connect to your Kubernetes cluster
- Kubernetes 1.25+ with a default StorageClass and a kubeconfig at `~/.kube/config` (override with `TF_VAR_kubeconfig_path`)

## Deployment Instructions

For existing installations, review the pinned chart versions in `values.tf` and back up persistent data before upgrading. Check the target cluster and review the plan before applying.

1. Clone this repository:
```
git clone https://github.com/pooyanazad/Infrastructure-Monitoring-Stack.git
cd Infrastructure-Monitoring-Stack
```

2. Initialize Terraform:
```
terraform init
```

3. Review the Terraform plan:
```
terraform plan
```

4. Apply the configuration:
```
terraform apply
```

5. Access Grafana:
```
# Get the Grafana admin password
kubectl get secret --namespace monitoring grafana -o jsonpath="{.data.admin-password}" | base64 --decode

# Port-forward to access Grafana
kubectl port-forward --namespace monitoring svc/grafana 3000:80
```

Then open your browser and navigate to http://localhost:3000

## Check alerting

Run `kubectl -n monitoring port-forward svc/prometheus-server 9090:80` and open [Rules](http://localhost:9090/rules) to check the loaded groups. Check Alertmanager under [Status](http://localhost:9090/status).

## Customization

- Update the `cloudwatch-exporter-config.yml` file to monitor additional AWS services
- Modify the `alertmanager.yml` file to configure different notification channels
- Add or modify dashboard configurations in `grafana-dashboards.yaml`
- Update alert rules in `prometheus-rules.yml`

## File Structure

- `main.tf`, `versions.tf` and `values.tf` define the releases, providers and chart settings.
- `cloudwatch-exporter-config.yml`: Configuration for AWS CloudWatch metrics to collect
- `alertmanager.yml`: Alertmanager configuration with notification settings
- `grafana-dashboards.yaml`: Grafana dashboard configurations
- `prometheus-rules.yml`: Prometheus alerting rules

## Optional Slack notifications

After the first deployment, provision a Secret in `monitoring` with the webhook URL in the key `webhook`. Set `TF_VAR_slack_webhook_secret` to the Secret name, then review the plan and apply again. Keep the URL out of Git and Terraform variables. Leave the variable unset to disable Slack.

## Important Notes

- Grafana generates an admin password on first install. Rotate any previous default password in existing installations.
- Prometheus loads `prometheus-rules.yml` on apply. Alertmanager mounts the configuration Secret and sends no external notifications by default.
- Make sure your AWS credentials have permissions to read CloudWatch metrics.


## Validation

With Terraform 1.7+ run the same checks as CI. Tests use mock providers and require no cluster credentials.

```sh
terraform fmt -check -recursive
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
```

## Contact
- pooyan.azadparvar@gmail.com
