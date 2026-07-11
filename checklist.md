# AKS Project · Checklist (10 pts)

Deliverable file required by the assignment (`~/aks-project/checklist.md`).
Tick each box as you go; the parenthetical command is the proof to show on camera.

- [ ] **01 · Configure the environment** (1 pt)
  Install Azure CLI + Terraform + kubectl. `az login` → `az account show` → pick a region.
- [ ] **02 · Granting permissions** (1 pt)
  Service principal with **Contributor**. Save the credentials Terraform will use (export as `ARM_*`).
  Note: this SP is how *Terraform* talks to Azure — it is **not** the cluster identity.
- [ ] **03 · Create Azure resource group** (1 pt)
  One RG holds everything. Here it is created by Terraform (`azurerm_resource_group`).
- [ ] **04 · Create an Azure storage account** (optional · 0 pts)
  Skip unless you want remote Terraform state. Not needed for the grade.
- [ ] **05 · Create SSH keys** (1.5 pts)
  `ssh-keygen -t rsa -b 4096 -f ~/.ssh/aks_rsa`. Public key feeds `linux_profile.ssh_key`.
- [ ] **06 · Terraform script** (1.5 pts)
  `provider "azurerm"`, `azurerm_resource_group`, `azurerm_kubernetes_cluster`, `kube_admin_config` output.
- [ ] **07 · Running the Terraform script** (2 pts)
  `terraform init / plan / apply`. Prove the cluster is up: `kubectl get nodes` against the kubeconfig output.
- [ ] **08 · Deploying an application to AKS** (2 pts)
  `kubectl apply -f k8s/` (ConfigMap + Deployment + LoadBalancer Service). The external IP serves the interactive walkthrough page (`web/index.html`).

## Cross-cutting (don't skip)
- [ ] Record the **walkthrough video** running the commands live (the centerpiece of the submission).
- [ ] Push Terraform code + manifests + README to a **public GitHub repo**; submit the URL.
- [ ] `terraform destroy` at the end of every working session so AKS nodes don't burn credit.

## Pre-submit safety
- [ ] `.gitignore` excludes `terraform.tfvars`, `kubeconfig.yaml`, `*.tfstate`, SP credentials, private SSH key.
- [ ] `git status` shows none of the above are staged before the first commit.
