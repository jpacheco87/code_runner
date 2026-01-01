# Release Workflow Examples

## Quick Reference

**Current Version:** `v1.0.0` (set in Makefile)

**Tag Strategy:**
- `make build-latest` → `latest` + `v1.0.0`
- `make build-pinned` → `v1.0.0` + `stable`

## Common Workflows

### 1. Creating Your First Release

```bash
# Build and push production version
make build-pinned
```

**Result:**
- `jpacheco87/codebuild-runner:v1.0.0`
- `jpacheco87/codebuild-runner:stable`

### 2. Patch Release (v1.0.0 → v1.0.1)

Bug fixes, security patches, no tool version changes.

```bash
# 1. Update version in Makefile
sed -i '' 's/VERSION := v1.0.0/VERSION := v1.0.1/' Makefile

# 2. Verify change
grep VERSION Makefile

# 3. Build and push
make build-pinned

# 4. Verify tags
make push
```

**Result:**
- `jpacheco87/codebuild-runner:v1.0.1` (new)
- `jpacheco87/codebuild-runner:stable` (now points to v1.0.1)

### 3. Minor Release (v1.0.1 → v1.1.0)

New features, updated tool versions, non-breaking changes.

```bash
# 1. Check latest tool versions
make check-versions

# 2. Update Makefile
# Edit VERSION:
VERSION := v1.1.0

# Edit tool versions in build-pinned target:
--build-arg TERRAFORM_VERSION=1.15.0 \
--build-arg TERRAGRUNT_VERSION=0.97.0 \

# 3. Build and push
make build-pinned

# 4. Test the new version
docker pull jpacheco87/codebuild-runner:v1.1.0
docker run --rm jpacheco87/codebuild-runner:v1.1.0 terraform version
```

**Result:**
- `jpacheco87/codebuild-runner:v1.1.0` (new)
- `jpacheco87/codebuild-runner:stable` (now points to v1.1.0)

### 4. Major Release (v1.1.0 → v2.0.0)

Breaking changes, major tool version updates.

```bash
# 1. Update VERSION in Makefile
VERSION := v2.0.0

# 2. Update tool versions for major changes
--build-arg TERRAFORM_VERSION=2.0.0 \
--build-arg KUBECTL_VERSION=2.0.0 \

# 3. Build and push
make build-pinned

# 4. Announce breaking changes to users
```

**Result:**
- `jpacheco87/codebuild-runner:v2.0.0` (new major version)
- `jpacheco87/codebuild-runner:stable` (now points to v2.0.0)
- `jpacheco87/codebuild-runner:v1.1.0` (still available for users)

### 5. Development/Testing with Latest Tools

Quickly test newest tool versions without creating a release.

```bash
# Build with latest tool versions
make build-latest
```

**Result:**
- `jpacheco87/codebuild-runner:latest` (updated)
- `jpacheco87/codebuild-runner:v1.1.0` (snapshot of this build)

**Use case:** Test if new Terraform version breaks your infrastructure.

## Release Checklist

### Before Release

- [ ] Check latest tool versions: `make check-versions`
- [ ] Update `VERSION` in Makefile
- [ ] Update tool versions in `build-pinned` target (if needed)
- [ ] Test locally: `make build-local && make test`
- [ ] Review CHANGES.md

### Create Release

- [ ] Build and push: `make build-pinned`
- [ ] Verify tags: `make push`
- [ ] Test the new image:
  ```bash
  docker pull jpacheco87/codebuild-runner:stable
  docker run --rm jpacheco87/codebuild-runner:stable terraform version
  ```

### After Release

- [ ] Update CHANGES.md with new version
- [ ] Tag git repository: `git tag v1.1.0 && git push --tags`
- [ ] Create GitHub release with notes
- [ ] Notify users of new version

## Rollback Strategy

If a release has issues:

```bash
# Users can pin to previous version
docker pull jpacheco87/codebuild-runner:v1.0.0

# Or quickly create a hotfix
VERSION := v1.1.1
make build-pinned
```

Old versions remain available on Docker Hub, so users can always roll back.

## Version History Example

```
v1.0.0 (2025-01-01) - Initial release
  - Terraform 1.14.3
  - Terragrunt 0.96.1
  - Packer 1.14.3

v1.0.1 (2025-01-15) - Security patch
  - Updated base image for CVE fix
  - Same tool versions

v1.1.0 (2025-02-01) - Feature update
  - Terraform 1.15.0
  - Added support for new AWS regions
  - Improved build caching

v2.0.0 (2025-06-01) - Major update
  - Terraform 2.0.0 (BREAKING)
  - kubectl 2.0.0
  - Removed deprecated tools
```

## Continuous Integration Example

Automate releases with GitHub Actions:

```yaml
name: Build and Release

on:
  push:
    tags:
      - 'v*'

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3
      
      - name: Login to Docker Hub
        uses: docker/login-action@v3
        with:
          username: jpacheco87
          password: ${{ secrets.DOCKERHUB_TOKEN }}
      
      - name: Extract version from tag
        id: version
        run: echo "VERSION=${GITHUB_REF#refs/tags/}" >> $GITHUB_OUTPUT
      
      - name: Update VERSION in Makefile
        run: sed -i "s/VERSION := .*/VERSION := ${{ steps.version.outputs.VERSION }}/" Makefile
      
      - name: Build and push
        run: make build-pinned
```

## Tips

1. **Always test locally first**: `make build-local && make test`
2. **Document changes**: Update CHANGES.md before release
3. **Semantic versioning**: Follow major.minor.patch strictly
4. **Git tags**: Match Docker tags with git tags for traceability
5. **Communication**: Announce breaking changes to users

## Questions?

- See [DOCKER_HUB.md](DOCKER_HUB.md) for complete guide
- See [VERSION_MANAGEMENT.md](VERSION_MANAGEMENT.md) for version strategy
- See [README.md](README.md) for full documentation
