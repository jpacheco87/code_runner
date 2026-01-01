# Version Management Guide

## Overview

This Dockerfile uses intelligent version detection that can automatically fetch the latest stable versions or use pinned versions for reproducibility.

## How It Works

### Build Arguments

The Dockerfile accepts these build arguments:
- `TERRAFORM_VERSION` (default: `latest`)
- `TERRAGRUNT_VERSION` (default: `latest`)
- `PACKER_VERSION` (default: `latest`)
- `KUBECTL_VERSION` (default: `latest`)
- `HELM_VERSION` (default: `latest`)

### Auto-Detection Logic

When a build argument is set to `latest`, the Dockerfile:

1. **Queries the API** - Fetches release information from GitHub or official sources
2. **Extracts Version** - Parses the version number from the API response
3. **Downloads Binary** - Fetches the appropriate binary for the architecture
4. **Verifies Install** - Runs version check to confirm successful installation

### Example: Terraform Installation

```dockerfile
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
```

## Usage Examples

### 1. Development Build (Always Latest)

Perfect for local development and testing:

```bash
docker build \
  --build-arg TERRAFORM_VERSION=latest \
  --build-arg TERRAGRUNT_VERSION=latest \
  --build-arg PACKER_VERSION=latest \
  --build-arg KUBECTL_VERSION=latest \
  --build-arg HELM_VERSION=latest \
  -t codebuild-runner:dev .
```

**Pros:**
- Always have the latest features
- Automatic security updates
- No version tracking needed

**Cons:**
- Non-reproducible builds
- Potential breaking changes
- Not suitable for production

### 2. Production Build (Pinned Versions)

Recommended for CI/CD and production:

```bash
# First, check latest versions
./check-versions.sh

# Then build with specific versions
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  --build-arg PACKER_VERSION=1.14.3 \
  --build-arg KUBECTL_VERSION=1.35.0 \
  --build-arg HELM_VERSION=4.0.4 \
  -t codebuild-runner:v1.0.0 .
```

**Pros:**
- Reproducible builds
- Controlled updates
- Predictable behavior
- Easy rollbacks

**Cons:**
- Manual version management
- Requires periodic updates
- May miss security patches

### 3. Hybrid Approach (Selective Pinning)

Pin critical tools, use latest for others:

```bash
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  --build-arg PACKER_VERSION=latest \
  --build-arg KUBECTL_VERSION=latest \
  --build-arg HELM_VERSION=latest \
  -t codebuild-runner:hybrid .
```

**Use when:**
- Terraform versions are critical to your infrastructure
- Other tools can safely auto-update
- Balancing stability with freshness

## Version Sources

### GitHub Releases API
Used for: Terraform, Terragrunt, Packer, Helm, eksctl

```bash
curl -s https://api.github.com/repos/{org}/{repo}/releases/latest | jq -r '.tag_name'
```

**Repositories:**
- `hashicorp/terraform`
- `gruntwork-io/terragrunt`
- `hashicorp/packer`
- `helm/helm`
- `weaveworks/eksctl`

### Kubernetes Stable Channel
Used for: kubectl

```bash
curl -L -s https://dl.k8s.io/release/stable.txt
```

### AWS CLI
Always uses latest from official AWS installer (no version selection)

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-{arch}.zip"
```

## Best Practices

### 1. Development Workflow
```bash
# Daily development
docker build --build-arg TERRAFORM_VERSION=latest -t codebuild-runner:dev .

# Test your infrastructure code
docker run -it --rm -v $(pwd):/workspace codebuild-runner:dev
```

### 2. Production Workflow
```bash
# Check versions monthly
./check-versions.sh > versions-$(date +%Y-%m).txt

# Build with pinned versions
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  -t codebuild-runner:prod-v1.0.0 .

# Tag and push to ECR
docker tag codebuild-runner:prod-v1.0.0 ${ECR_REPO}:prod-v1.0.0
docker push ${ECR_REPO}:prod-v1.0.0
```

### 3. Version Testing
```bash
# Build test image with new versions
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  -t codebuild-runner:test-tf-1.14.3 .

# Test with your infrastructure
docker run -it --rm \
  -v $(pwd):/workspace \
  codebuild-runner:test-tf-1.14.3 \
  terraform plan

# If successful, promote to production
docker tag codebuild-runner:test-tf-1.14.3 codebuild-runner:prod-v1.1.0
```

## Troubleshooting

### API Rate Limiting

If you hit GitHub API rate limits during build:

```bash
# Authenticate to get higher limits
export GITHUB_TOKEN=your_token_here

# Modify Dockerfile to use authentication
curl -H "Authorization: token $GITHUB_TOKEN" \
  -s https://api.github.com/repos/hashicorp/terraform/releases/latest
```

### Version Not Found

If a specific version doesn't exist:

```bash
# Check available versions
curl -s https://api.github.com/repos/hashicorp/terraform/releases | jq -r '.[].tag_name'

# Use a known version
docker build --build-arg TERRAFORM_VERSION=1.14.2 -t codebuild-runner:test .
```

### Network Issues During Build

If version detection fails:

```bash
# Fall back to specific versions
docker build \
  --build-arg TERRAFORM_VERSION=1.14.3 \
  --build-arg TERRAGRUNT_VERSION=0.96.1 \
  -t codebuild-runner:offline .
```

## Version History Tracking

Keep a log of versions used in production:

```bash
# After successful build
docker run --rm codebuild-runner:prod-v1.0.0 bash -c \
  "terraform version && terragrunt --version && packer version" \
  > versions/prod-v1.0.0.txt

# Commit to version control
git add versions/
git commit -m "Record tool versions for prod-v1.0.0"
```

## Automated Updates

Create a GitHub Action or CI/CD pipeline:

```yaml
# .github/workflows/update-versions.yml
name: Check Tool Versions

on:
  schedule:
    - cron: '0 0 * * 1'  # Weekly on Monday
  workflow_dispatch:

jobs:
  check-versions:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Check for updates
        run: ./check-versions.sh
        
      - name: Build test image
        run: |
          docker build \
            --build-arg TERRAFORM_VERSION=latest \
            -t codebuild-runner:test .
            
      - name: Test image
        run: |
          docker run --rm codebuild-runner:test terraform version
          
      - name: Create PR if versions changed
        # Use a bot to create PR with new versions
```

## Migration Guide

### From Old Fixed Versions

If you're using the old Dockerfile with hardcoded versions:

**Old way:**
```dockerfile
ENV TERRAFORM_VERSION=1.9.8
```

**New way:**
```bash
# Development
docker build --build-arg TERRAFORM_VERSION=latest .

# Production
docker build --build-arg TERRAFORM_VERSION=1.14.3 .
```

### Updating Existing Builds

```bash
# Check current versions in your image
docker run --rm your-image:current terraform version

# Build new image with updated version
docker build --build-arg TERRAFORM_VERSION=1.14.3 -t your-image:new .

# Test new image
docker run --rm your-image:new terraform version

# Deploy when ready
docker tag your-image:new your-image:latest
```
