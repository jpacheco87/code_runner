# AWS CodeBuild Runner Image for GitHub Actions

This Docker image provides a comprehensive environment for running Infrastructure as Code (IaC) and cloud operations in AWS CodeBuild, with support for GitHub Actions workflows.

## Features

### Intelligent Version Management
- **Automatic Latest Version Detection**: Build with `latest` to automatically fetch the newest stable releases
- **Version Pinning**: Specify exact versions for reproducible builds
- **Multi-Architecture Support**: Built for both **amd64** (x86_64) and **arm64** (aarch64)

### Pre-installed Tools

#### Infrastructure as Code
- **Terraform** - Infrastructure provisioning (auto-detects from GitHub releases)
- **Terragrunt** - Terraform wrapper (auto-detects from GitHub releases)
- **Packer** - Image building (auto-detects from GitHub releases)
- **AWS CDK** - Cloud Development Kit with Node.js 20.x

#### Kubernetes & Container Tools
- **kubectl** - Kubernetes CLI (auto-detects from official stable channel)
- **Helm** - Kubernetes package manager
- **eksctl** - EKS cluster management
- **Docker CLI** - Container operations

#### AWS Tools
- **AWS CLI v2** - AWS command line interface (always latest)
- **AWS Session Manager Plugin** - SSM sessions

#### Security & Linting
- **tflint** - Terraform linter
- **tfsec** - Terraform security scanner
- **trivy** - Container and IaC security scanner
- **checkov** - IaC security and compliance scanning
- **cfn-lint** - CloudFormation linter

#### Configuration Management
- **Ansible** - Configuration management and automation
- **pre-commit** - Git hook framework
- **yamllint** - YAML linting
- **yq** - YAML processor

## Building the Image

### Quick Start with Makefile

The easiest way to build and manage images:

```bash
# Check latest available versions
make check-versions

# Build and test locally (single architecture, fast)
make build-local
make test

# Build and push multi-arch to Docker Hub (both amd64 and arm64)
make build-latest    # Tags: latest + v1.0.0 (latest tool versions)
make build-pinned    # Tags: v1.0.0 + stable (pinned tool versions)
```

**All builds push to:** `jpacheco87/codebuild-runner`

**Semantic Versioning:** Update `VERSION` in Makefile for new releases

### Option 1: Build Locally for Testing

Fast single-architecture build with latest versions:

```bash
make build-local
```

### Option 2: Build Multi-Arch with Latest Versions

Automatically fetches the latest stable releases and pushes to Docker Hub:

```bash
make build-latest
```

**Tags created:**
- `jpacheco87/codebuild-runner:latest` - Rolling latest
- `jpacheco87/codebuild-runner:v1.0.0` - Semantic version snapshot

**Architectures:** linux/amd64, linux/arm64

**Use case:** Development, testing, staying current with tool updates

### Option 3: Build Multi-Arch with Pinned Versions (Recommended for Production)

Pin specific tool versions for reproducible builds:

```bash
make build-pinned
```

**Tags created:**
- `jpacheco87/codebuild-runner:v1.0.0` - Semantic version with pinned tools
- `jpacheco87/codebuild-runner:stable` - Alias for production-ready release

**Architectures:** linux/amd64, linux/arm64

**Use case:** Production, CI/CD, reproducible environments

### Option 4: Manual Docker Build

If you prefer not to use the Makefile:

```bash
# Local build
docker buildx build \
  --platform linux/arm64 \
  --build-arg TERRAFORM_VERSION=latest \
  -t jpacheco87/codebuild-runner:local \
  --load .

# Multi-arch build and push
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  --build-arg TERRAFORM_VERSION=latest \
  --build-arg TERRAGRUNT_VERSION=latest \
  --build-arg PACKER_VERSION=latest \
  -t jpacheco87/codebuild-runner:latest \
  --push .
```

### Using Pre-built Images from Docker Hub

```bash
# Pull the latest
docker pull jpacheco87/codebuild-runner:latest

# Pull stable production version
docker pull jpacheco87/codebuild-runner:stable

# Run interactively
docker run -it --rm \
  -v $(pwd):/workspace \
  jpacheco87/codebuild-runner:latest \
  bash
```

### Push to ECR
```bash
# Authenticate to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Tag the image
docker tag codebuild-runner:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner:latest

# Push to ECR
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner:latest
```

## Usage in AWS CodeBuild

### Pull from Docker Hub

Configure your CodeBuild project to use the pre-built image from Docker Hub:

**Image:** `jpacheco87/codebuild-runner:stable`

### buildspec.yml Example
```yaml
version: 0.2

phases:
  pre_build:
    commands:
      - echo "Running in jpacheco87/codebuild-runner image"
      - aws --version
      - terraform version
  
  build:
    commands:
      - echo "Running infrastructure deployment"
      - cd terraform
      - terraform init
      - terraform plan
      - terraform apply -auto-approve
  
  post_build:
    commands:
      - echo "Build completed"
```

### CodeBuild Project Configuration

When creating a CodeBuild project:

1. Choose **Custom image**
2. Select **Other registry** (for Docker Hub)
3. Enter image: `jpacheco87/codebuild-runner:stable`
4. Enable **Privileged mode** if you need Docker-in-Docker

### Alternative: Use ECR

If you prefer to use ECR:

```bash
# Pull from Docker Hub and push to ECR
make push-ecr ECR_REPO=123456789.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner
```

Then configure CodeBuild to use your ECR repository.

## Using with GitHub Actions

This image can be used as a custom runner environment for GitHub Actions workflows executed in AWS CodeBuild. To integrate with GitHub Actions:

### Option 1: CodeBuild as GitHub Actions Runner
Use AWS CodeBuild integration for GitHub Actions (available in GitHub Enterprise):
- Configure GitHub webhook to trigger CodeBuild
- Use this image as the build environment
- CodeBuild executes GitHub Actions workflows

### Option 2: Self-Hosted Runner (Advanced)
To add GitHub Actions runner capabilities, extend this image:

```dockerfile
FROM <your-ecr-repo>/codebuild-runner:latest

# Install GitHub Actions runner
ARG RUNNER_VERSION=2.321.0
ARG ARCH=arm64  # or amd64

WORKDIR /actions-runner
RUN curl -o actions-runner.tar.gz -L \
    https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-${ARCH}-${RUNNER_VERSION}.tar.gz \
    && tar xzf actions-runner.tar.gz \
    && rm actions-runner.tar.gz \
    && ./bin/installdependencies.sh

# Configure runner at runtime with environment variables:
# GITHUB_TOKEN, GITHUB_REPOSITORY, RUNNER_NAME, etc.
```

## Version Management

### How Version Detection Works

When you set a build argument to `latest`, the Dockerfile:
1. Queries the GitHub API or official release channels
2. Parses the latest stable version tag
3. Downloads and installs that version
4. Verifies the installation

**For Terraform, Terragrunt, Packer:**
```bash
VERSION=$(curl -s https://api.github.com/repos/hashicorp/terraform/releases/latest | jq -r '.tag_name' | sed 's/v//')
```

**For kubectl:**
```bash
VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)
```

### Build Arguments Reference

| Argument | Default | Example Values | API Source |
|----------|---------|----------------|------------|
| `TERRAFORM_VERSION` | `latest` | `1.14.3`, `latest` | GitHub API |
| `TERRAGRUNT_VERSION` | `latest` | `0.96.1`, `latest` | GitHub API |
| `PACKER_VERSION` | `latest` | `1.14.3`, `latest` | GitHub API |
| `KUBECTL_VERSION` | `latest` | `1.35.0`, `latest` | Kubernetes stable.txt |
| `HELM_VERSION` | `latest` | `4.0.4`, `latest` | GitHub API |

### Version Pinning Strategy

**For CI/CD Pipelines (Production):**
```bash
# Pin exact versions for reproducibility
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  --build-arg PACKER_VERSION=1.14.3 \
  -t myrepo.ecr.us-east-1.amazonaws.com/codebuild-runner:1.0.0 .
```

**For Development:**
```bash
# Use latest to stay current
docker build \
  --build-arg TERRAFORM_VERSION=latest \
  --build-arg TERRAGRUNT_VERSION=latest \
  -t codebuild-runner:dev .
```

### Checking Current Versions

Run the helper script to see latest available versions:
```bash
./check-versions.sh
```

Output example:
```
Checking latest versions of tools...
====================================
Terraform:  1.14.3
Terragrunt: 0.96.1
Packer:     1.14.3
kubectl:    1.35.0
Helm:       4.0.4
eksctl:     0.221.0
```



## Working Directory

Default working directory: `/workspace`

## Installed Packages

Base Ubuntu 22.04 LTS with essential development tools:
- curl, wget, git, jq, unzip
- gnupg, software-properties-common
- ca-certificates, apt-transport-https
- build-essential
- python3-pip, python3-venv
- openssh-client, rsync
- vim, less, groff

## Security Considerations

- This image includes Docker CLI but not Docker daemon (Docker-in-Docker requires privileged mode)
- All tools are from official sources (HashiCorp, AWS, Kubernetes, etc.)
- Regular updates recommended for security patches
- Consider scanning the image with Trivy before deployment

## Maintenance

### Updating Tool Versions

**Option 1: Rebuild with latest (easiest)**
```bash
docker build --build-arg TERRAFORM_VERSION=latest -t codebuild-runner:latest .
```

**Option 2: Check and pin specific versions**
```bash
# Check what's available
./check-versions.sh

# Build with specific versions
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  -t codebuild-runner:v1.0.0 .
```

### Regular Maintenance Schedule
- **Weekly**: Rebuild with `latest` for development/testing environments
- **Monthly**: Review and update pinned versions for production
- **As Needed**: Update when critical security patches are released

### Rebuild to get:
- Security patches for Ubuntu base image
- Updated packages from apt repositories
- Latest Python packages via pip
- Latest versions of CLI tools

## Troubleshooting

### Architecture Issues
The Dockerfile automatically detects architecture. If you encounter issues:
```bash
# Check your architecture
uname -m

# For Apple Silicon Macs, ensure Docker Desktop is configured correctly
# Build specifically for amd64 (AWS CodeBuild default):
docker buildx build --platform linux/amd64 -t codebuild-runner:latest .
```

### Build Failures
- Ensure you have sufficient disk space
- Check network connectivity for downloading packages
- Verify AWS CLI, Terraform, and other download URLs are accessible

## License

This Dockerfile is provided as-is for use in AWS CodeBuild environments.
