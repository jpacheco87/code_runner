# Quick Start Guide

## TL;DR

**Docker Hub:** `jpacheco87/codebuild-runner`

Build and test locally:
```bash
make dev
```

Build and push multi-arch to Docker Hub:
```bash
make build-latest    # Tags: latest + v1.0.0
make build-pinned    # Tags: v1.0.0 + stable
```

Use pre-built image:
```bash
docker pull jpacheco87/codebuild-runner:stable
```

Update version for new release:
```makefile
# Edit Makefile
VERSION := v1.1.0
```

Check what's available:
```bash
make check-versions
```

## Quick Commands

### Pull Pre-built Image
```bash
# Stable production version
docker pull jpacheco87/codebuild-runner:stable

# Latest with newest tools
docker pull jpacheco87/codebuild-runner:latest

# Specific semantic version
docker pull jpacheco87/codebuild-runner:v1.0.0
```

### Check Latest Versions
```bash
./check-versions.sh
# or
make check-versions
```

### Build Options

**Local testing (fast, single architecture):**
```bash
make build-local
make test
```

**Multi-arch development (pushes to Docker Hub):**
```bash
make build-latest
```

**Multi-arch production (pushes to Docker Hub):**
```bash
make build-pinned
```

**Using Docker directly:**
```bash
# Local
docker buildx build --platform linux/arm64 \
  --build-arg TERRAFORM_VERSION=latest \
  -t jpacheco87/codebuild-runner:local \
  --load .

# Multi-arch and push
docker buildx build --platform linux/amd64,linux/arm64 \
  --build-arg TERRAFORM_VERSION=latest \
  -t jpacheco87/codebuild-runner:latest \
  --push .
```

### Test Image
```bash
make test
# or
docker run --rm jpacheco87/codebuild-runner:latest terraform version
```

### Use Interactively
```bash
docker run -it --rm \
  -v $(pwd):/workspace \
  jpacheco87/codebuild-runner:latest \
  bash
```

### Push to ECR (Optional)
```bash
# Authenticate
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Push (pulls from Docker Hub first)
make push-ecr ECR_REPO=<account-id>.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner
```

## What's Installed

- **IaC Tools**: Terraform, Terragrunt, Packer, AWS CDK
- **Kubernetes**: kubectl, Helm, eksctl
- **AWS**: AWS CLI v2, Session Manager Plugin
- **Security**: tflint, tfsec, trivy, checkov, cfn-lint
- **Config Mgmt**: Ansible, pre-commit, yamllint, yq
- **Containers**: Docker CLI

## Key Features

✅ **Auto-version detection** - Use `latest` to automatically get newest versions
✅ **Version pinning** - Specify exact versions for reproducibility  
✅ **Multi-architecture** - Works on both amd64 and arm64
✅ **Production-ready** - Comprehensive security and IaC tooling

## Common Workflows

### Development Workflow
```bash
# Build and test locally (fast)
make dev

# When satisfied, push to Docker Hub
make build-latest
```

### Production Workflow
```bash
# Check versions
make check-versions

# Build and push production images
make prod
```

### Use Pre-built Images
```bash
# Pull stable version
docker pull jpacheco87/codebuild-runner:stable

# Use in your project
docker run --rm \
  -v $(pwd):/workspace \
  jpacheco87/codebuild-runner:stable \
  terraform plan
```

### Update Workflow
```bash
# Check for new versions
./check-versions.sh

# Rebuild and push with latest
make build-latest

# Test
docker pull jpacheco87/codebuild-runner:latest
docker run --rm jpacheco87/codebuild-runner:latest terraform version

# If good, build production with pinned versions
make build-pinned
```

## Files Overview

- **Dockerfile** - Multi-arch image with auto-version detection
- **check-versions.sh** - Check latest available tool versions
- **Makefile** - Convenient build commands
- **README.md** - Full documentation
- **VERSION_MANAGEMENT.md** - Detailed version management guide
- **buildspec.yml** - Example AWS CodeBuild configuration
- **CHANGES.md** - Change history

## Need Help?

- Read full docs: `README.md`
- Version management: `VERSION_MANAGEMENT.md`
- See changes: `CHANGES.md`
- Run: `make help`

## Version Strategy

**For Production:**
- Pin specific versions
- Test before deploying
- Track versions in git

**For Development:**
- Use `latest` for all tools
- Rebuild regularly
- Stay current with features

## Quick Troubleshooting

**Build fails?**
- Check network connectivity
- Try pinning versions instead of `latest`
- Ensure Docker has enough resources

**Wrong architecture?**
- Build for amd64: `make build-amd64`
- Specify platform: `--platform linux/amd64`

**Old versions?**
- Rebuild with: `make build-latest`
- Check updates: `make check-versions`
