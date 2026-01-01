# Docker Hub Deployment Guide

## Configuration

This project is configured to build and push multi-architecture images to Docker Hub.

**Docker Hub Repository:** `jpacheco87/codebuild-runner`

**Supported Architectures:**
- `linux/amd64` - For AWS CodeBuild and most servers
- `linux/arm64` - For Apple Silicon Macs and AWS Graviton

## Prerequisites

1. **Docker Desktop** with buildx enabled (already configured)
2. **Docker Hub account** logged in:
   ```bash
   docker login
   ```

## Quick Commands

### Development Workflow

**Build and test locally:**
```bash
make build-local    # Build for your current architecture
make test          # Run tests
make versions      # Show installed versions
```

**Or combined:**
```bash
make dev           # Builds, tests, and shows versions
```

### Production Workflow

**Build and push with latest versions:**
```bash
make build-latest
```
This will:
- Build for both amd64 and arm64
- Auto-detect latest tool versions
- Push to Docker Hub with tags: `latest` and `dev`

**Build and push with pinned versions:**
```bash
make build-pinned
```
This will:
- Build for both amd64 and arm64  
- Use specific pinned versions
- Push to Docker Hub with tags: `v1.0.0` and `stable`

**Complete production workflow:**
```bash
make prod
```
This runs `check-versions` then `build-pinned`

### Check What's Available

```bash
make check-versions
```
Shows latest versions of all tools from their official sources.

## Available Make Targets

| Command | Description |
|---------|-------------|
| `make help` | Show all available commands |
| `make check-versions` | Check latest tool versions |
| `make build-local` | Build single-arch for local testing |
| `make build-latest` | Build multi-arch with latest versions and push |
| `make build-pinned` | Build multi-arch with pinned versions and push |
| `make build-amd64` | Build amd64 only (for testing) |
| `make test` | Test the local image |
| `make versions` | Show installed tool versions |
| `make clean` | Remove all local images |
| `make push` | Show push information |
| `make pull` | Pull latest from Docker Hub |
| `make push-ecr` | Push to AWS ECR |
| `make dev` | Quick dev workflow (build-local + test + versions) |
| `make prod` | Production workflow (check-versions + build-pinned) |
| `make all` | Build and push all variants |

## Docker Hub Tags

After building, your images will be available with these tags:

**Development tags (from `make build-latest`):**
- `jpacheco87/codebuild-runner:latest` - Always the newest tool versions
- `jpacheco87/codebuild-runner:v1.0.0` - Semantic version tag

**Production tags (from `make build-pinned`):**
- `jpacheco87/codebuild-runner:v1.0.0` - Semantic version with pinned tool versions
- `jpacheco87/codebuild-runner:stable` - Alias for stable production release

**Local testing tag:**
- `jpacheco87/codebuild-runner:local` (not pushed)

### Semantic Versioning

The `VERSION` variable in the Makefile controls the semantic version tag:

```makefile
VERSION := v1.0.0
```

**When to update:**
- **Major version (v2.0.0)**: Breaking changes, major tool version updates
- **Minor version (v1.1.0)**: New features, non-breaking updates
- **Patch version (v1.0.1)**: Bug fixes, security patches

**Workflow:**
1. Update `VERSION := v1.1.0` in Makefile
2. Run `make build-pinned` to create new versioned release
3. The `stable` tag automatically points to the new version

## Usage Examples

### 1. Daily Development

```bash
# Build and test locally (fast, uses cache)
make dev

# When satisfied, push to Docker Hub with latest + semantic version
make build-latest
```

This creates:
- `jpacheco87/codebuild-runner:latest`
- `jpacheco87/codebuild-runner:v1.0.0`

### 2. Production Release

```bash
# Check what versions are available
make check-versions

# Update version in Makefile if needed
# Edit: VERSION := v1.1.0

# Build and push production images with pinned tool versions
make prod
```

This creates:
- `jpacheco87/codebuild-runner:v1.1.0`
- `jpacheco87/codebuild-runner:stable`

### 3. Quick Test Without Building

```bash
# Pull from Docker Hub
make pull

# Run a command
docker run --rm jpacheco87/codebuild-runner:latest terraform version
```

### 4. Use in AWS CodeBuild

```yaml
# buildspec.yml
version: 0.2

phases:
  pre_build:
    commands:
      - echo "Using jpacheco87/codebuild-runner image"
      - terraform version
      - aws --version
  
  build:
    commands:
      - terraform init
      - terraform plan
```

Configure CodeBuild to use: `jpacheco87/codebuild-runner:stable`

### 5. Use Locally for Development

```bash
# Run interactively
docker run -it --rm \
  -v $(pwd):/workspace \
  jpacheco87/codebuild-runner:latest \
  bash

# Run specific command
docker run --rm \
  -v $(pwd):/workspace \
  jpacheco87/codebuild-runner:latest \
  terraform plan
```

### 6. Push to AWS ECR (Optional)

If you need to use ECR instead of Docker Hub:

```bash
# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  123456789.dkr.ecr.us-east-1.amazonaws.com

# Pull from Docker Hub and push to ECR
make push-ecr ECR_REPO=123456789.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner
```

## Multi-Architecture Details

### How It Works

When you run `make build-latest` or `make build-pinned`:

1. **Buildx creates multi-arch manifest**
   - Builds for both amd64 and arm64
   - Creates a manifest list pointing to both

2. **Automatic platform selection**
   - When you pull on amd64, you get the amd64 image
   - When you pull on arm64, you get the arm64 image
   - Same tag works on both platforms!

3. **Pushed to Docker Hub**
   - Multi-arch manifest is automatically pushed
   - Both architecture variants are available

### Verify Multi-Arch

```bash
# Inspect the manifest
docker buildx imagetools inspect jpacheco87/codebuild-runner:latest

# You should see both:
# - linux/amd64
# - linux/arm64
```

## Build Times

Approximate build times:

- **First build**: 15-20 minutes (downloads all tools)
- **Subsequent builds**: 2-5 minutes (uses cache)
- **Multi-arch build**: 20-30 minutes (builds both architectures)
- **Local build**: 1-2 minutes (single arch, uses cache)

## Updating Versions

To create a new release:

1. **Update tool versions** (if needed):
   ```bash
   make check-versions
   ```

2. **Update semantic version in Makefile**:
   ```makefile
   # Change from:
   VERSION := v1.0.0
   
   # To:
   VERSION := v1.1.0
   ```

3. **Update build-pinned target** (if pinning new tool versions):
   ```makefile
   --build-arg TERRAFORM_VERSION=1.15.0 \
   --build-arg TERRAGRUNT_VERSION=0.97.0 \
   ```

4. **Build and push**:
   ```bash
   make build-pinned
   ```

This creates:
- `jpacheco87/codebuild-runner:v1.1.0` (new version)
- `jpacheco87/codebuild-runner:stable` (updated to point to v1.1.0)

### Version Numbering Guide

Follow semantic versioning (semver):

- **v1.0.0 → v2.0.0**: Major tool version updates (e.g., Terraform 1.x → 2.x), breaking changes
- **v1.0.0 → v1.1.0**: Minor updates (e.g., Terraform 1.14 → 1.15), new tools added
- **v1.0.0 → v1.0.1**: Patch updates (e.g., security fixes, Dockerfile optimizations)

## Troubleshooting

### Build fails with "push access denied"

Make sure you're logged in:
```bash
docker login
# Enter your Docker Hub credentials
```

### Multi-arch build is slow

This is normal for the first build. Subsequent builds use cache and are much faster.

### Want to build without pushing?

Use local builds instead:
```bash
make build-local    # For testing
make build-amd64    # For amd64 testing
```

### Need to rebuild without cache?

```bash
docker buildx build --no-cache \
  --platform linux/amd64,linux/arm64 \
  -t jpacheco87/codebuild-runner:latest \
  --push .
```

## CI/CD Integration

You can automate this in GitHub Actions:

```yaml
name: Build and Push

on:
  push:
    branches: [main]
  schedule:
    - cron: '0 0 * * 1'  # Weekly

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3
      
      - name: Login to Docker Hub
        uses: docker/login-action@v3
        with:
          username: ${{ secrets.DOCKERHUB_USERNAME }}
          password: ${{ secrets.DOCKERHUB_TOKEN }}
      
      - name: Build and push
        run: make build-latest
```

## Best Practices

1. **Use `stable` tag for production** - It's more predictable
2. **Use `latest` tag for development** - Always has newest tools
3. **Pin versions in critical environments** - Use `v1.0.0` tags
4. **Rebuild weekly** - Stay current with security patches
5. **Test locally first** - Use `make dev` before pushing

## Support

For issues or questions:
- Check the [README.md](README.md) for full documentation
- See [VERSION_MANAGEMENT.md](VERSION_MANAGEMENT.md) for version details
- Review [QUICKSTART.md](QUICKSTART.md) for quick reference
