# Projet Cloud — Full Stack AWS Deployment

> Angular 19 + Node.js + MySQL deployed on AWS with Terraform — VPC, ALB, Auto Scaling Group, RDS — built from scratch without Elastic Beanstalk.

---

## Table of Contents

1. [What the Project Does](#1-what-the-project-does)
2. [Architecture](#2-architecture)
3. [How a Request Works — Step by Step](#3-how-a-request-works--step-by-step)
4. [AWS Components Explained](#4-aws-components-explained)
5. [File Structure](#5-file-structure)
6. [main.tf Explained Line by Line](#6-maintf-explained-line-by-line)
7. [Deployment Guide](#7-deployment-guide)
8. [Session Workflow](#8-session-workflow)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. What the Project Does

This project deploys a full-stack **User Management** web application on AWS:

- **Create, read, update, delete users** stored in MySQL
- **Angular 19** frontend served by nginx
- **Node.js / Express** REST API backend
- **MySQL 8.0** database on Amazon RDS
- **All infrastructure built from code** using Terraform — no clicking in the console

The entire stack is deployed automatically with one command: `terraform apply`

---

## 2. Architecture

```
                          INTERNET
                              │
                    ┌─────────▼──────────┐
                    │  Frontend EC2       │
                    │  Ubuntu + nginx     │
                    │  Serves Angular app │
                    │  (public subnet)    │
                    └─────────┬──────────┘
                              │ API calls to ALB DNS
                    ┌─────────▼──────────┐
                    │  ALB               │
                    │  App Load Balancer │
                    │  (public subnets)  │
                    └────┬──────────┬────┘
                         │          │
              ┌──────────▼──┐  ┌────▼──────────┐
              │ Backend EC2 │  │ Backend EC2   │
              │ AZ-A        │  │ AZ-B          │
              │ Amazon Linux│  │ Amazon Linux  │
              │ Node.js+nginx│  │ Node.js+nginx │
              │ (private)   │  │ (private)     │
              └──────┬──────┘  └──────┬────────┘
                     │                │
              ┌──────▼────────────────▼────────┐
              │  RDS MySQL 8.0                  │
              │  (private subnets)              │
              │  Not accessible from internet   │
              └─────────────────────────────────┘
```

**Traffic flow:**
```
User → Frontend EC2 (port 80) → Angular app loads in browser
     → Angular calls ALB DNS   → ALB forwards to backend EC2
     → Backend queries RDS     → Returns JSON to browser
```

---

## 3. How a Request Works — Step by Step

### Loading the app
1. User opens `http://<frontend-ip>` in browser
2. nginx on the Frontend EC2 serves the pre-built Angular HTML/JS files
3. Angular boots in the browser and reads `environment.prod.ts` to find the API URL
4. The API URL is `http://<ALB-DNS>/api/users` — patched at boot time by the userdata script

### Fetching users
1. Angular calls `GET http://<ALB-DNS>/api/users`
2. The **ALB** receives the request on port 80
3. ALB checks the **Target Group** for healthy backend instances
4. ALB forwards the request to one backend EC2 (round-robin)
5. **nginx** on the backend EC2 receives it on port 80 and proxies to Node.js on port 3000
6. **Node.js** runs `SELECT * FROM users` on **RDS MySQL**
7. RDS returns rows → Node.js sends JSON → ALB returns to browser → Angular renders the list

### Auto Scaling
- CloudWatch watches CPU usage across all backend EC2s
- If CPU > 70%, the **ASG** automatically launches new instances
- New instances boot, clone the repo, start Node.js — and join the Target Group automatically

---

## 4. AWS Components Explained

### VPC (Virtual Private Cloud)
Your own private network on AWS — completely isolated from other AWS customers. Think of it as your own data center in the cloud. CIDR `10.0.0.0/16` means you have 65,536 private IP addresses available inside it.

### Subnets
Subdivisions of the VPC, each locked to one Availability Zone (a physically separate data center):

| Subnet | CIDR | AZ | Purpose |
|---|---|---|---|
| public-a | 10.0.1.0/24 | us-east-1a | Frontend EC2, ALB, NAT Gateway |
| public-b | 10.0.3.0/24 | us-east-1b | ALB second AZ |
| private-a | 10.0.2.0/24 | us-east-1a | Backend EC2s, RDS |
| private-b | 10.0.4.0/24 | us-east-1b | Backend EC2s, RDS |

Public subnets have a route to the Internet Gateway — resources here are reachable from the internet. Private subnets have no public IP — resources here are invisible from the internet.

### Internet Gateway (IGW)
The door between your VPC and the internet. Without it, nothing in the VPC can send or receive internet traffic. Attached to the VPC and referenced in the public route table.

### NAT Gateway
Sits in the public subnet. Lets private EC2s make **outbound** requests (git clone, npm install) without being reachable from the internet. When a private EC2 runs `git clone`, traffic goes: `Private EC2 → NAT Gateway → GitHub → NAT Gateway → Private EC2`. The internet only sees the NAT's public IP.

### Route Tables
GPS rules for each subnet:
- **Public route table**: `0.0.0.0/0 → Internet Gateway` — all traffic goes to the internet
- **Private route table**: `0.0.0.0/0 → NAT Gateway` — outbound traffic goes through the proxy

### Security Groups
Stateful firewalls per resource. This project chains them — instead of allowing IP ranges, each layer only accepts traffic from the previous layer's security group:

| Security Group | Allows inbound | Port |
|---|---|---|
| `alb-sg` | Internet `0.0.0.0/0` | 80 |
| `ec2-sg` | Only from `alb-sg` | 80 |
| `rds-sg` | Only from `ec2-sg` | 3306 |
| `frontend-sg` | Internet `0.0.0.0/0` | 80, 22 |

This means: even if someone knows your RDS endpoint, they cannot connect to it — their IP is not an allowed security group.

### Application Load Balancer (ALB)
Receives HTTP traffic from the internet on port 80 and distributes it across healthy backend EC2 instances. Has three sub-components:
- **Listener**: watches port 80 for incoming connections
- **Target Group**: the pool of backend EC2s that can receive traffic. Runs health checks every 30 seconds on `GET /` — if an instance fails 3 checks it is removed from rotation
- **Listener Rule**: forwards all traffic to the Target Group

### Launch Template
A recipe for creating backend EC2 instances. Contains: which AMI (OS), instance type, security group, IAM profile, and the **User Data script** that runs automatically on first boot — installing Node.js, cloning the repo, writing the `.env` file, and starting the systemd service.

### Auto Scaling Group (ASG)
Uses the Launch Template to maintain a fleet of backend EC2 instances:
- `min_size = 2` — always at least 2 running (high availability)
- `desired_capacity = 2` — normal operating number
- `max_size = 4` — never more than 4

If an instance crashes or fails health checks, ASG launches a replacement automatically. The CPU scaling policy adds instances when average CPU > 70%.

### Amazon RDS (MySQL)
Managed MySQL 8.0 database. AWS handles OS patching, backups, and storage. Placed in private subnets with `publicly_accessible = false` — completely invisible from the internet. Only accessible from EC2 instances in the `ec2-sg` security group.

### random_id
Generates a unique 8-character hex suffix (e.g., `a3f92c1b`) used in all resource names. This prevents "already exists" errors when redeploying — each deployment gets unique names like `app-alb-a3f92c1b`, `app-tg-a3f92c1b`, etc.

---

## 5. File Structure

```
project/
│
├── backend/
│   ├── index.js          ← Express REST API (CRUD users)
│   └── package.json      ← "start": "node index.js"
│
├── frontend/
│   ├── src/
│   │   ├── environments/
│   │   │   ├── environment.ts       ← dev: localhost:3000
│   │   │   └── environment.prod.ts  ← prod: REPLACE_API_URL
│   │   └── app/
│   ├── angular.json
│   └── package.json
│
└── terraform/
    ├── main.tf              ← entire infrastructure in one file
    ├── variables.tf         ← input parameter declarations
    ├── outputs.tf           ← prints URLs after apply
    ├── terraform.tfvars     ← your values (never commit this)
    ├── userdata_frontend.sh ← Ubuntu boot script for Angular
    └── userdata_backend.sh  ← Amazon Linux boot script for Node.js
```

---

## 6. main.tf Explained Line by Line

### Provider block
```hcl
terraform {
  required_providers {
    aws    = { source = "hashicorp/aws", version = "~> 5.0" }
    random = { source = "hashicorp/random", version = "~> 3.0" }
  }
}
provider "aws" { region = "us-east-1" }
```
Tells Terraform to use AWS in us-east-1 and also the random provider for generating unique suffixes. Credentials come from environment variables — nothing is hardcoded.

### Random suffix
```hcl
resource "random_id" "suffix" { byte_length = 4 }
locals { suffix = random_id.suffix.hex }
```
Generates a unique 8-character ID once per deployment. All resource names use `${local.suffix}` so they never conflict with leftover resources from expired sessions.

### AMI data sources
```hcl
data "aws_ami" "al2023" { ... }  # Amazon Linux 2023 for backend
data "aws_ami" "ubuntu" { ... }  # Ubuntu 22.04 for frontend
```
Automatically finds the latest AMI IDs — you never need to hardcode them. Backend uses Amazon Linux 2023 (`dnf`, `ec2-user`) because it's what the working friend's script uses. Frontend uses Ubuntu 22.04 (`apt`, `ubuntu`) because Mariem's working script uses it.

### VPC and networking
Creates the isolated network, 4 subnets across 2 AZs, Internet Gateway, NAT Gateway, and route tables. Each subnet is associated with its route table via `aws_route_table_association`.

### Security Groups
Four firewalls chained together. The key design is `security_groups = [aws_security_group.alb_sg.id]` — this allows traffic from instances attached to `alb-sg`, not from a specific IP range.

### RDS
```hcl
resource "aws_db_instance" "mysql" {
  identifier  = "mydb-${local.suffix}"
  engine      = "mysql"
  multi_az    = false        # Academy doesn't support Multi-AZ
  monitoring_interval = 0   # Academy doesn't support enhanced monitoring
  skip_final_snapshot = true # so terraform destroy doesn't hang
}
```
Three settings are specific to AWS Academy: no Multi-AZ, no enhanced monitoring, skip final snapshot.

### ALB + Target Group + Listener
```hcl
resource "aws_lb" "app_alb" { ... }          # the load balancer
resource "aws_lb_target_group" "app_tg" { }  # pool of backends
resource "aws_lb_listener" "http" { ... }    # port 80 → target group
```
These three work together. The ALB receives traffic, the listener defines what to do with it (forward to target group), and the target group holds the list of healthy backends.

### Launch Template (backend boot script)
The `user_data` is a heredoc script that runs on every EC2 created by the ASG:
1. Installs Node.js, npm, git, nginx via `dnf`
2. Clones your backend GitHub repo to `/home/ec2-user/app`
3. Runs `npm install`
4. Writes `.env` with DB credentials injected by Terraform
5. Creates a systemd service to keep Node.js running
6. Configures nginx to proxy port 80 → port 3000
7. Starts both services

### Auto Scaling Group
```hcl
resource "aws_autoscaling_group" "app_asg" {
  min_size         = 2
  desired_capacity = 2
  max_size         = 4
  vpc_zone_identifier = [private_a, private_b]  # spread across 2 AZs
  health_check_type   = "ELB"                   # ALB controls health
}
```

### Frontend EC2
Single Ubuntu instance in the public subnet. Uses `templatefile()` to inject the ALB DNS name, GitHub token, and frontend repo URL into `userdata_frontend.sh`. The script clones the frontend repo, patches `environment.prod.ts` with the real ALB URL using `sed`, runs `ng build --configuration production`, and serves the result with nginx. `depends_on = [aws_lb_listener.http]` ensures the ALB is ready before the frontend boots.

---

## 7. Deployment Guide

### Prerequisites
- [Terraform](https://developer.hashicorp.com/terraform/downloads) installed
- AWS Academy account with active sandbox
- GitHub repo with backend and frontend code

### GitHub repo structure required
```
your-repo/
├── backend/
│   ├── index.js
│   └── package.json     ← must have "start": "node index.js"
└── frontend/
    ├── src/
    │   └── environments/
    │       ├── environment.ts
    │       └── environment.prod.ts  ← must contain "REPLACE_API_URL"
    ├── angular.json
    └── package.json
```

`environment.prod.ts` must be exactly:
```typescript
export const environment = {
  production: true,
  apiUrl: 'REPLACE_API_URL'
};
```

### terraform.tfvars
```hcl
github_backend_repo  = "Aloulou22/your-backend-repo"
github_frontend_repo = "github.com/Aloulou22/your-frontend-repo"
github_token         = "ghp_xxxxxxxxxxxx"
key_pair_name        = "vockey"
db_username          = "admin"
db_password          = "YourPassword123!"
db_name              = "mydatabase"
```

---

## 8. Session Workflow

### Start of every session
```bash
# 1. Export credentials from AWS Academy → Lab → AWS Details → Show
export AWS_ACCESS_KEY_ID="ASIA..."
export AWS_SECRET_ACCESS_KEY="xxxx..."
export AWS_SESSION_TOKEN="FwoG..."

# 2. Deploy (first time: terraform init first)
terraform init   # only first time
terraform apply
```

**Expected times:**
| Resource | Time |
|---|---|
| VPC + Subnets + IGW | ~30 sec |
| NAT Gateway | ~2 min |
| RDS MySQL | ~8 min |
| ALB + ASG | ~2 min |
| Frontend EC2 + ng build | ~10 min |
| **Total** | **~15-20 min** |

### After apply — outputs
```
alb_dns_name   = "app-alb-a3f92c1b.us-east-1.elb.amazonaws.com"
frontend_url   = "http://34.x.x.x"
backend_url    = "http://app-alb-a3f92c1b.us-east-1.elb.amazonaws.com/api/users"
```

Open `frontend_url` in browser. Test `backend_url` to verify API works.

### End of every session
```bash
terraform destroy
```
Always destroy before your session ends. This prevents leftover resources and VPC limit errors in the next session.

### If frontend needs to be rebuilt
```bash
# When you push new frontend code to GitHub
terraform destroy -target=aws_instance.frontend
terraform apply
```

---

## 9. Troubleshooting

### 502 Bad Gateway on frontend
Backend EC2s are still booting. Wait 3-5 minutes and refresh. Check: `http://<alb-dns>/` — when it returns JSON, the backend is ready.

### Frontend shows old localhost:3000 URL
`environment.prod.ts` in your GitHub repo doesn't have `REPLACE_API_URL`. Make sure the file contains exactly `apiUrl: 'REPLACE_API_URL'`, push to GitHub, then:
```bash
terraform destroy -target=aws_instance.frontend
terraform apply
```

### "already exists" errors on terraform apply
You have leftover resources from a previous session. Go to AWS Console and delete them manually:
- EC2 → Load Balancers
- EC2 → Target Groups
- RDS → Subnet Groups
- VPC → Elastic IPs

Then delete state and reapply:
```bash
del terraform.tfstate
del terraform.tfstate.backup
terraform apply
```

### SSH into frontend for debugging
```bash
ssh -i vockey.pem ubuntu@<frontend-ip>
sudo tail -100 /var/log/user-data.log
```

### Check backend logs via AWS Console
```
EC2 → Instances → select backend instance → Connect → Session Manager
sudo journalctl -u backend -n 50
```

---

