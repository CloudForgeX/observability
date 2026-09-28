# Observability Stack on AWS EC2 (Terraform)

Terraform code that provisions a Prometheus-based monitoring stack on AWS. A Docker Compose stack (Prometheus and Alertmanager) runs on one EC2 instance and scrapes a second EC2 instance running Node Exporter. Network access is restricted with security groups.

> **Status:** Proof of concept / lab environment. See [Known limitations](#known-limitations--hardening-roadmap) before using anything like this in production.

---

## Architecture

```mermaid
flowchart LR
    Admin["Admin (your IP /32)"]
    subgraph VPC["AWS VPC (us-east-1a, public subnet)"]
        direction LR
        subgraph MON["EC2: observability-instance"]
            Prom["Prometheus :9090"]
            AM["Alertmanager :9093"]
        end
        subgraph TGT["EC2: observe-practice-vm"]
            NE["Node Exporter :9100"]
        end
    end
    Admin -- "SSH :22" --> MON
    Admin -- "SSH :22, metrics :9100" --> TGT
    Prom -- "scrape :9100 (SG-to-SG rule)" --> NE
```

| Component | Purpose |
|---|---|
| `observability-instance` | Runs the monitoring stack with Docker Compose (Prometheus, Alertmanager) |
| `observe-practice-vm` | Scrape target running Node Exporter v1.7.0 as a systemd service |
| VPC, public subnet, IGW, route table | Network foundation |
| Security groups | Restrict SSH and metrics access (see [Security](#security-controls)) |
| `remote-state/` | Terraform remote state setup |

---

## Repository structure

```
.
├── provider.tf          # AWS provider configuration
├── vpc.tf               # VPC
├── subnet.tf            # Public subnet
├── igw.tf               # Internet gateway
├── route-table.tf       # Routing for the public subnet
├── security-group.tf    # Security groups and rules
├── ec2.tf               # Monitoring instance and Node Exporter VM
├── variables.tf         # Input variables
├── locals.tf            # Local values
├── outputs.tf           # Outputs
├── scripts/             # Files copied to the instance during provisioning
│   ├── docker-compose.yml
│   ├── prometheus.yml
│   └── alertmanager.yml
└── remote-state/        # Terraform remote state setup
```

---

## How it works

1. Terraform creates the network (VPC, subnet, internet gateway, route table) and two security groups.
2. **Monitoring instance:** after launch, Terraform connects over SSH and:
   - updates the OS and installs Docker and the Docker Compose plugin
   - copies `docker-compose.yml`, `prometheus.yml` and `alertmanager.yml` from `scripts/`
   - runs `docker compose up -d`
3. **Node Exporter VM:** `user_data` bootstraps it on first boot:
   - creates a dedicated `node_exporter` system user with no home directory and no login shell
   - downloads Node Exporter v1.7.0, installs it to `/usr/local/bin`, and runs it as a systemd service under that user
4. The Node Exporter VM has an explicit `depends_on` on the monitoring instance so ordering is deterministic.

---

## Prerequisites

- An AWS account and credentials configured locally (`aws configure` or environment variables)
- [Terraform](https://developer.hashicorp.com/terraform/install) 1.x
- An existing EC2 key pair in `us-east-1` and its private key file on your machine
- Your public IP address, used to restrict SSH and metrics access

---

## Usage

```bash
git clone https://github.com/chikechiagbaizu/observability.git
cd observability

terraform init

terraform plan \
  -var "admin_ip=<YOUR_PUBLIC_IP>" \
  -var "private_key=<PATH_TO_PRIVATE_KEY.pem>"

terraform apply \
  -var "admin_ip=<YOUR_PUBLIC_IP>" \
  -var "private_key=<PATH_TO_PRIVATE_KEY.pem>"
```

Tear everything down when finished to avoid charges:

```bash
terraform destroy \
  -var "admin_ip=<YOUR_PUBLIC_IP>" \
  -var "private_key=<PATH_TO_PRIVATE_KEY.pem>"
```

### Variables

| Variable | Description | Default |
|---|---|---|
| `admin_ip` | Your public IP (no CIDR suffix; `/32` is appended in the rules) | none, required |
| `private_key` | Path to the SSH private key used by Terraform provisioners | none, required |
| `instance_type` | Map of instance sizes per environment | `t3.micro` for DEV/QA/PROD |
| `environment` | Map of environment tag values | `DEV-ENV` / `QA-ENV` / `PROD-ENV` |

### Accessing the services

After `apply`, use the instance's public IP:

| Service | URL |
|---|---|
| Prometheus | `http://<monitoring-public-ip>:9090` |
| Alertmanager | `http://<monitoring-public-ip>:9093` |

To confirm scraping works, open **Status → Targets** in Prometheus. The Node Exporter target should show as `UP`.

---

## Security controls

What this repository implements:

| Control | Detail |
|---|---|
| **Restricted SSH** | Port 22 on both instances is limited to `admin_ip/32`, not the open internet |
| **Security-group-to-security-group rule** | Node Exporter (`:9100`) accepts scrape traffic only from the monitoring instance's security group, plus your admin IP for debugging |
| **Least-privilege service account** | Node Exporter runs as a dedicated `node_exporter` user with no home directory and `/bin/false` shell, not as root |
| **Separate security groups per role** | Monitoring and target hosts have independent rule sets |
| **Encrypted-in-transit provisioning** | Terraform provisions over SSH with a key pair (no password auth) |
| **Ephemeral, tagged infrastructure** | Resources are tagged by environment; root volumes use `delete_on_termination` so nothing is orphaned after destroy |
| **No secrets in code** | The SSH private key path is supplied at runtime as a variable |

---

## Known limitations & hardening roadmap

This is a learning and lab project. The items below are the gaps between the current state and a production-grade deployment, listed so they are visible rather than hidden.

**Should be fixed first**

- [ ] **Restrict the observability UI ports.** Ports `9090`, `9091`, `9093` and `3000` are currently open to `0.0.0.0/0` in `security-group.tf`. Change these ingress rules to `"${var.admin_ip}/32"`, or put the services behind a reverse proxy.
- [ ] **Add authentication and TLS.** Front the stack with Nginx or an ALB using HTTPS and basic auth or SSO. Prometheus and Alertmanager have no authentication by default.

**Infrastructure hardening**

- [ ] Enforce IMDSv2 (`metadata_options { http_tokens = "required" }`)
- [ ] Encrypt EBS root volumes (`encrypted = true`, KMS key)
- [ ] Restrict egress rules (currently allow-all)
- [ ] Replace SSH access with AWS Systems Manager Session Manager and remove port 22
- [ ] Move the monitoring host to a private subnet behind a NAT gateway or load balancer
- [ ] Parameterize the AMI ID, key pair name and availability zone (currently hardcoded in `ec2.tf`) using an AMI data source
- [ ] Pin the Docker Compose plugin version instead of downloading `latest`
- [ ] Verify the Node Exporter download checksum
- [ ] Enable VPC Flow Logs and CloudWatch alarms on the instances

**Observability improvements**

- [ ] Persistent volumes for Prometheus data and a retention policy
- [ ] Alert rules and a working Alertmanager receiver (Slack or email)
- [ ] Grafana dashboards provisioned as code
- [ ] Replace provisioner-based configuration with user data, Ansible, or a pre-baked AMI

---

## Cost note

Two `t3.micro` instances with 20 GB gp3 volumes. Run `terraform destroy` when you're done.

---

## Tech stack

Terraform · AWS (EC2, VPC, Security Groups) · Docker & Docker Compose · Prometheus · Alertmanager · Node Exporter · systemd

## Author

**Chike Chiagbaizu**: Odoo Developer & GCP Cloud Architect
[GitHub](https://github.com/chikechiagbaizu) · [LinkedIn](https://www.linkedin.com/in/chike-chiagbaizu-15343aa3/)
