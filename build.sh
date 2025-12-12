#!/bin/bash
set -e

# Configuration
AWS_REGION="${AWS_REGION:-ap-northeast-1}"
AWS_ACCOUNT_ID="${AWS_ACCOUNT_ID:-$(aws sts get-caller-identity --query Account --output text)}"
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_NAME="${IMAGE_NAME:-aws-imds-packet-analyzer}"

# Platform: linux/amd64 for standard EKS nodes, linux/arm64 for Graviton
PLATFORM="${PLATFORM:-linux/amd64}"

echo "Building for platform: ${PLATFORM}"
echo "ECR Registry: ${ECR_REGISTRY}"

# ECR login
echo "Logging in to ECR..."
aws ecr get-login-password --region ${AWS_REGION} | \
  docker login --username AWS --password-stdin ${ECR_REGISTRY}

# Create ECR repository if not exists
echo "Creating ECR repository if not exists..."
aws ecr describe-repositories --repository-names ${IMAGE_NAME} --region ${AWS_REGION} 2>/dev/null || \
  aws ecr create-repository --repository-name ${IMAGE_NAME} --region ${AWS_REGION}

TIMESTAMP=$(date +%Y%m%d-%H%M%S)

# Build AL2023 image
echo ""
echo "Building AL2023 image..."
docker buildx build \
  --platform ${PLATFORM} \
  -f Dockerfile \
  -t ${ECR_REGISTRY}/${IMAGE_NAME}:al2023 \
  -t ${ECR_REGISTRY}/${IMAGE_NAME}:al2023-${TIMESTAMP} \
  --push \
  .

echo "✓ AL2023 image pushed"

# Build AL2 image
echo ""
echo "Building AL2 image..."
docker buildx build \
  --platform ${PLATFORM} \
  -f Dockerfile.al2 \
  -t ${ECR_REGISTRY}/${IMAGE_NAME}:al2 \
  -t ${ECR_REGISTRY}/${IMAGE_NAME}:al2-${TIMESTAMP} \
  --push \
  .

echo "✓ AL2 image pushed"

echo ""
echo "Done! Images pushed:"
echo "  - ${ECR_REGISTRY}/${IMAGE_NAME}:al2023"
echo "  - ${ECR_REGISTRY}/${IMAGE_NAME}:al2"
