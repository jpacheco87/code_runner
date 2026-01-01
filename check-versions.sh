#!/bin/bash
# check-versions.sh - Check latest versions of tools

set -e

echo "Checking latest versions of tools..."
echo "===================================="

# Terraform
TERRAFORM_LATEST=$(curl -s https://api.github.com/repos/hashicorp/terraform/releases/latest | jq -r '.tag_name' | sed 's/v//')
echo "Terraform:  ${TERRAFORM_LATEST}"

# Terragrunt
TERRAGRUNT_LATEST=$(curl -s https://api.github.com/repos/gruntwork-io/terragrunt/releases/latest | jq -r '.tag_name' | sed 's/v//')
echo "Terragrunt: ${TERRAGRUNT_LATEST}"

# Packer
PACKER_LATEST=$(curl -s https://api.github.com/repos/hashicorp/packer/releases/latest | jq -r '.tag_name' | sed 's/v//')
echo "Packer:     ${PACKER_LATEST}"

# kubectl
KUBECTL_LATEST=$(curl -L -s https://dl.k8s.io/release/stable.txt | sed 's/v//')
echo "kubectl:    ${KUBECTL_LATEST}"

# Helm
HELM_LATEST=$(curl -s https://api.github.com/repos/helm/helm/releases/latest | jq -r '.tag_name' | sed 's/v//')
echo "Helm:       ${HELM_LATEST}"

# eksctl
EKSCTL_LATEST=$(curl -s https://api.github.com/repos/weaveworks/eksctl/releases/latest | jq -r '.tag_name')
echo "eksctl:     ${EKSCTL_LATEST}"

echo ""
echo "===================================="
echo "Build with latest versions:"
echo "docker build --build-arg TERRAFORM_VERSION=latest \\"
echo "             --build-arg TERRAGRUNT_VERSION=latest \\"
echo "             --build-arg PACKER_VERSION=latest \\"
echo "             --build-arg KUBECTL_VERSION=latest \\"
echo "             --build-arg HELM_VERSION=latest \\"
echo "             -t codebuild-runner:latest ."
echo ""
echo "Or with specific versions:"
echo "docker build --build-arg TERRAFORM_VERSION=${TERRAFORM_LATEST} \\"
echo "             --build-arg TERRAGRUNT_VERSION=${TERRAGRUNT_LATEST} \\"
echo "             --build-arg PACKER_VERSION=${PACKER_LATEST} \\"
echo "             --build-arg KUBECTL_VERSION=${KUBECTL_LATEST} \\"
echo "             --build-arg HELM_VERSION=${HELM_LATEST} \\"
echo "             -t codebuild-runner:latest ."
