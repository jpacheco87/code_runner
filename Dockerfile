FROM public.ecr.aws/docker/library/ubuntu:22.04

# Build arguments for version control
# Set to "latest" to auto-detect, or specify exact version
ARG TERRAFORM_VERSION=latest
ARG TERRAGRUNT_VERSION=latest
ARG PACKER_VERSION=latest
ARG KUBECTL_VERSION=latest
ARG HELM_VERSION=latest

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    TZ=UTC \
    PYTHON_VERSION=3.11

# Install base dependencies
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    git \
    jq \
    unzip \
    gnupg \
    software-properties-common \
    ca-certificates \
    apt-transport-https \
    build-essential \
    python3-pip \
    python3-venv \
    python3-dev \
    libffi-dev \
    libssl-dev \
    openssh-client \
    rsync \
    vim \
    less \
    groff \
    && rm -rf /var/lib/apt/lists/*

# Install AWS CLI v2 (supports both amd64 and arm64)
RUN ARCH=$(uname -m) \
    && if [ "$ARCH" = "aarch64" ]; then ARCH="aarch64"; else ARCH="x86_64"; fi \
    && curl "https://awscli.amazonaws.com/awscli-exe-linux-${ARCH}.zip" -o "awscliv2.zip" \
    && unzip awscliv2.zip \
    && ./aws/install \
    && rm -rf aws awscliv2.zip

# Install Terraform (supports both amd64 and arm64)
RUN ARCH=$(uname -m) && if [ "$ARCH" = "aarch64" ]; then ARCH="arm64"; else ARCH="amd64"; fi \
    && if [ "${TERRAFORM_VERSION}" = "latest" ]; then \
        VERSION=$(curl -s https://api.github.com/repos/hashicorp/terraform/releases/latest | jq -r '.tag_name' | sed 's/v//'); \
    else \
        VERSION=${TERRAFORM_VERSION}; \
    fi \
    && echo "Installing Terraform ${VERSION}" \
    && wget https://releases.hashicorp.com/terraform/${VERSION}/terraform_${VERSION}_linux_${ARCH}.zip \
    && unzip terraform_${VERSION}_linux_${ARCH}.zip \
    && mv terraform /usr/local/bin/ \
    && rm terraform_${VERSION}_linux_${ARCH}.zip \
    && terraform version

# Install Terragrunt (supports both amd64 and arm64)
RUN ARCH=$(uname -m) && if [ "$ARCH" = "aarch64" ]; then ARCH="arm64"; else ARCH="amd64"; fi \
    && if [ "${TERRAGRUNT_VERSION}" = "latest" ]; then \
        VERSION=$(curl -s https://api.github.com/repos/gruntwork-io/terragrunt/releases/latest | jq -r '.tag_name' | sed 's/v//'); \
    else \
        VERSION=${TERRAGRUNT_VERSION}; \
    fi \
    && echo "Installing Terragrunt ${VERSION}" \
    && wget https://github.com/gruntwork-io/terragrunt/releases/download/v${VERSION}/terragrunt_linux_${ARCH} \
    && chmod +x terragrunt_linux_${ARCH} \
    && mv terragrunt_linux_${ARCH} /usr/local/bin/terragrunt \
    && terragrunt --version

# Install Packer (supports both amd64 and arm64)
RUN ARCH=$(uname -m) && if [ "$ARCH" = "aarch64" ]; then ARCH="arm64"; else ARCH="amd64"; fi \
    && if [ "${PACKER_VERSION}" = "latest" ]; then \
        VERSION=$(curl -s https://api.github.com/repos/hashicorp/packer/releases/latest | jq -r '.tag_name' | sed 's/v//'); \
    else \
        VERSION=${PACKER_VERSION}; \
    fi \
    && echo "Installing Packer ${VERSION}" \
    && wget https://releases.hashicorp.com/packer/${VERSION}/packer_${VERSION}_linux_${ARCH}.zip \
    && unzip -o packer_${VERSION}_linux_${ARCH}.zip \
    && mv packer /usr/local/bin/ \
    && rm packer_${VERSION}_linux_${ARCH}.zip \
    && packer version

# Install kubectl (supports both amd64 and arm64)
RUN ARCH=$(uname -m) && if [ "$ARCH" = "aarch64" ]; then ARCH="arm64"; else ARCH="amd64"; fi \
    && if [ "${KUBECTL_VERSION}" = "latest" ]; then \
        VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt); \
    else \
        VERSION=v${KUBECTL_VERSION}; \
    fi \
    && echo "Installing kubectl ${VERSION}" \
    && curl -LO "https://dl.k8s.io/release/${VERSION}/bin/linux/${ARCH}/kubectl" \
    && chmod +x kubectl \
    && mv kubectl /usr/local/bin/ \
    && kubectl version --client

# Install Helm
RUN curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install Docker CLI (supports both amd64 and arm64)
RUN ARCH=$(dpkg --print-architecture) \
    && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg \
    && echo "deb [arch=${ARCH} signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null \
    && apt-get update \
    && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

# Install AWS CDK
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y nodejs \
    && npm install -g aws-cdk \
    && rm -rf /var/lib/apt/lists/*

# Install Python tools for IaC
RUN pip3 install --no-cache-dir \
    ansible \
    boto3 \
    botocore \
    cfn-lint \
    checkov \
    pre-commit \
    yamllint

# Install tflint
RUN curl -s https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash

# Install tfsec
RUN curl -s https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install_linux.sh | bash

# Install trivy for security scanning
RUN wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor -o /usr/share/keyrings/trivy.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -sc) main" | tee /etc/apt/sources.list.d/trivy.list \
    && apt-get update \
    && apt-get install -y trivy \
    && rm -rf /var/lib/apt/lists/*

# Install session manager plugin for AWS Systems Manager (supports both amd64 and arm64)
RUN ARCH=$(uname -m) \
    && if [ "$ARCH" = "aarch64" ]; then ARCH="arm64"; else ARCH="64bit"; fi \
    && curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/ubuntu_${ARCH}/session-manager-plugin.deb" -o "session-manager-plugin.deb" \
    && dpkg -i session-manager-plugin.deb \
    && rm session-manager-plugin.deb

# Install eksctl
RUN curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp \
    && mv /tmp/eksctl /usr/local/bin

# Install yq for YAML processing
RUN wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq \
    && chmod +x /usr/local/bin/yq

# Create workspace directory
RUN mkdir -p /workspace
WORKDIR /workspace

# Verify installations
RUN echo "=== Tool Versions ===" \
    && terraform version \
    && terragrunt --version \
    && packer version \
    && kubectl version --client \
    && helm version \
    && aws --version \
    && docker --version \
    && cdk --version \
    && ansible --version | head -n 1 \
    && tflint --version \
    && tfsec --version \
    && trivy --version \
    && eksctl version \
    && yq --version

# Set entrypoint
CMD ["/bin/bash"]