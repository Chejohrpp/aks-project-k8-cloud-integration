# AKS via Terraform — DevOps Junction

Provision an **Azure Kubernetes Service (AKS)** cluster with Terraform and deploy a
sample application (nginx) exposed through a LoadBalancer.

> Course: MIICC613 · Cloud Integrations.
> Tip: run `terraform destroy` at the end of every session — AKS nodes burn credit while running.

## What this does
- Creates a resource group and an AKS cluster (Free-tier control plane, 1 small node).
- Cluster authenticates to Azure with a **system-assigned managed identity**.
- Terraform authenticates to Azure with a **service principal** (separate thing).
- Deploys an nginx `Deployment` + `Service` (`LoadBalancer`) and exposes a public IP.

## Prerequisites
Install and verify:
```bash
az version
terraform version
kubectl version --client
```
Install references: Azure CLI (`https://aka.ms/InstallAzureCLIDeb` on Debian/WSL),
Terraform (HashiCorp apt repo or `tfenv`), kubectl (`az aks install-cli`).

**Windows (PowerShell):** install with winget instead:
```powershell
winget install Hashicorp.Terraform
winget install Microsoft.AzureCLI
winget install Kubernetes.kubectl
# open a NEW terminal afterwards so PATH picks them up
```
The bash blocks below have a PowerShell equivalent right after them where the
syntax differs.

## 1 · Configure the environment (deliverable 01)
```bash
az login                       # add --use-device-code if no browser opens
az account show                # confirm the right subscription
az account set --subscription "<SUB_ID>"   # if you have more than one
```

## 2 · Service principal for Terraform (deliverable 02)
Recommended path — scope at the subscription so Terraform can create the RG too:
```bash
SUB_ID=$(az account show --query id -o tsv)

az ad sp create-for-rbac \
  --name "sp-aks-terraform" \
  --role Contributor \
  --scopes "/subscriptions/$SUB_ID" \
  --output json
# Save appId / password / tenant somewhere safe (NOT in git).
```
Export the credentials Terraform reads:
```bash
export ARM_CLIENT_ID="<appId>"
export ARM_CLIENT_SECRET="<password>"
export ARM_TENANT_ID="<tenant>"
export ARM_SUBSCRIPTION_ID="$SUB_ID"
```
PowerShell:
```powershell
$SUB_ID = az account show --query id -o tsv
az ad sp create-for-rbac --name "sp-aks-terraform" --role Contributor --scopes "/subscriptions/$SUB_ID" --output json

$env:ARM_CLIENT_ID       = "<appId>"
$env:ARM_CLIENT_SECRET   = "<password>"
$env:ARM_TENANT_ID       = "<tenant>"
$env:ARM_SUBSCRIPTION_ID = $SUB_ID
# $env: vars last only for the current terminal — re-set them in each new session.
```

**Least-privilege alternative** (scope the SP to the RG only): an RG-scoped SP
cannot *create* the RG, so first `az group create -n rg-aks-project -l eastus2`,
scope the SP to `/subscriptions/$SUB_ID/resourceGroups/rg-aks-project`, then change
`azurerm_resource_group` in `main.tf` to a `data "azurerm_resource_group"` lookup.

## 3 · SSH keys (deliverable 05)
```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/aks_rsa -N ""
# Public key ~/.ssh/aks_rsa.pub is consumed by linux_profile.ssh_key in main.tf
```
PowerShell (Windows ships OpenSSH; `~` works the same here):
```powershell
ssh-keygen -t rsa -b 4096 -f "$env:USERPROFILE\.ssh\aks_rsa" -N '""'
```

## 4 · Terraform (deliverables 03 + 06)
```bash
cp terraform.tfvars.example terraform.tfvars   # PowerShell: Copy-Item works the same
# edit terraform.tfvars → set subscription_id (and tweak region/SKU if needed)

terraform init
terraform fmt
terraform validate
terraform plan -out tfplan
terraform apply tfplan         # ~3–5 min
```

## 5 · Prove the cluster is up (deliverable 07)
```bash
terraform output -raw kube_admin_config_raw > kubeconfig.yaml
export KUBECONFIG=$PWD/kubeconfig.yaml
kubectl get nodes              # nodes should be Ready
```
PowerShell — do **not** use `>` here (it writes UTF-16, which kubectl can't parse):
```powershell
terraform output -raw kube_admin_config_raw | Out-File kubeconfig.yaml -Encoding ascii
$env:KUBECONFIG = "$PWD\kubeconfig.yaml"
kubectl get nodes
```
(Alternative: `az aks get-credentials -g rg-aks-project -n aks-devops-junction`.)

## 6 · Deploy the app (deliverable 08)
```bash
kubectl apply -f k8s/          # ConfigMap + Deployment + Service
kubectl get pods -w            # wait for Running, then Ctrl-C
kubectl get svc nginx -w       # wait for EXTERNAL-IP (1–3 min), then Ctrl-C
curl http://<EXTERNAL-IP>      # returns the interactive walkthrough page
```
The page nginx serves is `web/index.html` — an interactive walkthrough of all
8 deliverables — shipped into the pod as the `nginx-html` ConfigMap mounted at
`/usr/share/nginx/html`. After editing the HTML, regenerate the ConfigMap:
```powershell
kubectl create configmap nginx-html --from-file=index.html=web/index.html --dry-run=client -o yaml | Out-File k8s/nginx-configmap.yaml -Encoding utf8
kubectl apply -f k8s/
kubectl rollout restart deployment nginx
```

## 7 · Tear down (every session)
```bash
terraform destroy              # removes cluster, LoadBalancer, public IP, RG
```

## Project structure
```
aks-project/
├── checklist.md             # the required deliverable
├── main.tf                  # provider, resource group, AKS cluster
├── variables.tf             # inputs + defaults
├── outputs.tf               # kube_admin_config_raw, etc.
├── terraform.tfvars.example # copy to terraform.tfvars (gitignored)
├── .gitignore
├── web/
│   └── index.html           # interactive walkthrough page nginx serves
├── k8s/
│   ├── nginx-app.yaml       # Deployment + LoadBalancer Service
│   └── nginx-configmap.yaml # generated from web/index.html (see section 6)
└── README.md
```

## Troubleshooting
**`terraform plan` seems to hang / produces no output for a long time.**
Do not run Terraform from a Google Drive / OneDrive / synced folder. The `azurerm`
provider is a ~237 MB executable that the cloud client streams down on first
access, and Terraform rewrites `terraform.tfstate` continuously during `apply` —
sync can stall the run and even corrupt state mid-write. Run from a **local
disk** (this repo lives at `C:\aks-project`); keep any cloud copy as a backup
only. The plan completes in ~20 s from local disk.

**It's not authenticating the way the assignment wants.** With no `ARM_*` set,
the provider silently falls back to your `az login`. That works, but deliverable
02 is graded on the **service principal** path — create the SP and export the
four `ARM_*` variables (section 2) before recording, or set at least
`ARM_SUBSCRIPTION_ID`.

## Cost & cleanup
Control plane is Free tier (no charge). Cost comes from the worker node
(`Standard_D2s_v3`, 1 node) and the LoadBalancer public IP. `terraform destroy`
removes all of it. Keep `node_count = 1` while developing.

## Security
This repo is public. Before the first commit, run `git status` and confirm that
`terraform.tfvars`, `kubeconfig.yaml`, `*.tfstate`, the SP credentials, and the
private SSH key are **not** staged — the `.gitignore` already excludes them.
