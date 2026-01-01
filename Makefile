.PHONY: help build build-latest build-pinned check-versions test clean push push-dockerhub

# Configuration
DOCKER_USER := jpacheco87
IMAGE_NAME := codebuild-runner
DOCKER_REPO := $(DOCKER_USER)/$(IMAGE_NAME)
# Semantic version - update this for each release
VERSION := v1.0.0

# Default target
help:
	@echo "AWS CodeBuild Runner - Build Commands"
	@echo "====================================="
	@echo ""
	@echo "Configuration:"
	@echo "  Docker Hub: $(DOCKER_REPO)"
	@echo "  Version:    $(VERSION)"
	@echo ""
	@echo "Tag Strategy:"
	@echo "  build-latest: latest + $(VERSION)"
	@echo "  build-pinned: $(VERSION) + stable"
	@echo ""
	@echo "Available targets:"
	@echo "  make check-versions  - Check latest available tool versions"
	@echo "  make build-latest    - Build multi-arch with latest versions"
	@echo "  make build-pinned    - Build multi-arch with pinned versions"
	@echo "  make test           - Test the built image"
	@echo "  make clean          - Remove built images"
	@echo "  make push           - Show tag information"
	@echo "  make push-ecr       - Push to ECR (requires ECR_REPO)"
	@echo ""

# Check what the latest versions are
check-versions:
	@./check-versions.sh

# Build multi-arch with all latest versions (default)
build-latest:
	docker buildx build \
		--platform linux/amd64,linux/arm64 \
		--build-arg TERRAFORM_VERSION=latest \
		--build-arg TERRAGRUNT_VERSION=latest \
		--build-arg PACKER_VERSION=latest \
		--build-arg KUBECTL_VERSION=latest \
		--build-arg HELM_VERSION=latest \
		-t $(DOCKER_REPO):latest \
		-t $(DOCKER_REPO):$(VERSION) \
		--push .

# Build multi-arch with pinned versions (production)
build-pinned:
	docker buildx build \
		--platform linux/amd64,linux/arm64 \
		--build-arg TERRAFORM_VERSION=1.14.3 \
		--build-arg TERRAGRUNT_VERSION=0.96.1 \
		--build-arg PACKER_VERSION=1.14.3 \
		--build-arg KUBECTL_VERSION=1.35.0 \
		--build-arg HELM_VERSION=4.0.4 \
		-t $(DOCKER_REPO):$(VERSION) \
		-t $(DOCKER_REPO):stable \
		--push .

# Build and load locally for testing (single arch)
build-local:
	docker buildx build \
		--platform linux/arm64 \
		--build-arg TERRAFORM_VERSION=latest \
		--build-arg TERRAGRUNT_VERSION=latest \
		--build-arg PACKER_VERSION=latest \
		--build-arg KUBECTL_VERSION=latest \
		--build-arg HELM_VERSION=latest \
		-t $(DOCKER_REPO):local \
		--load .

# Build for amd64 only and load (for AWS CodeBuild testing)
build-amd64:
	docker buildx build \
		--platform linux/amd64 \
		--build-arg TERRAFORM_VERSION=latest \
		--build-arg TERRAGRUNT_VERSION=latest \
		--build-arg PACKER_VERSION=latest \
		--build-arg KUBECTL_VERSION=latest \
		--build-arg HELM_VERSION=latest \
		-t $(DOCKER_REPO):amd64 \
		--load .

# Test the built image
test:
	@echo "Testing $(DOCKER_REPO):local..."
	@docker run --rm $(DOCKER_REPO):local aws --version
	@docker run --rm $(DOCKER_REPO):local terraform version
	@docker run --rm $(DOCKER_REPO):local terragrunt --version
	@docker run --rm $(DOCKER_REPO):local packer version
	@docker run --rm $(DOCKER_REPO):local kubectl version --client
	@docker run --rm $(DOCKER_REPO):local helm version
	@docker run --rm $(DOCKER_REPO):local docker --version
	@echo "✅ All tests passed!"

# Show installed versions
versions:
	@docker run --rm $(DOCKER_REPO):local bash -c '\
		echo "=== Installed Tool Versions ===" && \
		terraform version && echo && \
		terragrunt --version && echo && \
		packer version && echo && \
		kubectl version --client && echo && \
		helm version && echo && \
		aws --version && echo && \
		docker --version && echo && \
		cdk --version'

# Clean up images
clean:
	docker rmi -f $(DOCKER_REPO):latest || true
	docker rmi -f $(DOCKER_REPO):$(VERSION) || true
	docker rmi -f $(DOCKER_REPO):stable || true
	docker rmi -f $(DOCKER_REPO):local || true
	docker rmi -f $(DOCKER_REPO):amd64 || true

# Push to Docker Hub (images are pushed during build with --push flag)
push:
	@echo "✅ Multi-arch images are automatically pushed during build"
	@echo ""
	@echo "Latest builds (from make build-latest):"
	@echo "  docker pull $(DOCKER_REPO):latest"
	@echo "  docker pull $(DOCKER_REPO):$(VERSION)"
	@echo ""
	@echo "Pinned builds (from make build-pinned):"
	@echo "  docker pull $(DOCKER_REPO):$(VERSION)"
	@echo "  docker pull $(DOCKER_REPO):stable"

# Pull from Docker Hub
pull:
	docker pull $(DOCKER_REPO):latest

# Push to ECR (requires ECR_REPO variable)
push-ecr:
	@if [ -z "$(ECR_REPO)" ]; then \
		echo "Error: ECR_REPO variable not set"; \
		echo "Usage: make push-ecr ECR_REPO=123456789.dkr.ecr.us-east-1.amazonaws.com/codebuild-runner"; \
		exit 1; \
	fi
	@echo "Note: Pull multi-arch image from Docker Hub first..."
	docker pull $(DOCKER_REPO):latest
	docker tag $(DOCKER_REPO):latest $(ECR_REPO):latest
	docker push $(ECR_REPO):latest
	@echo "✅ Pushed to $(ECR_REPO):latest"

# Quick development workflow
dev: build-local test versions
	@echo "✅ Development image ready: $(DOCKER_REPO):local"

# Production workflow
prod: check-versions build-pinned
	@echo "✅ Production images pushed to Docker Hub:"
	@echo "   $(DOCKER_REPO):$(VERSION)"
	@echo "   $(DOCKER_REPO):stable"

# Build and push all tags
all: build-latest build-pinned
	@echo "✅ All images built and pushed to Docker Hub"
