#!/bin/bash
# =============================================================================
# OpenFOAM Base Image Build Script
# Target: linux/arm64
# =============================================================================

set -e

# Configuration
IMAGE_NAME="openfoam-base"
IMAGE_TAG="ubuntu2404-arm64"
PLATFORM="linux/arm64"
DOCKERFILE="Dockerfile"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN} OpenFOAM Base Image Build Script${NC}"
echo -e "${GREEN} Target Platform: ${PLATFORM}${NC}"
echo -e "${GREEN}========================================${NC}"

# -----------------------------------------------------------------------------
# Step 1: Check Docker installation
# -----------------------------------------------------------------------------
echo -e "\n${YELLOW}[1/4] Checking Docker installation...${NC}"
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Error: Docker is not installed.${NC}"
    exit 1
fi
echo -e "${GREEN}Docker found: $(docker --version)${NC}"

# -----------------------------------------------------------------------------
# Step 2: Setup QEMU for cross-platform build (if needed)
# -----------------------------------------------------------------------------
echo -e "\n${YELLOW}[2/4] Setting up QEMU for cross-platform build...${NC}"

# Check if buildx is available
if ! docker buildx version &> /dev/null; then
    echo -e "${RED}Error: Docker buildx is not available.${NC}"
    echo "Please install Docker Desktop or enable buildx plugin."
    exit 1
fi

# Register QEMU handlers (requires root/sudo on first run)
echo "Registering QEMU handlers for multi-arch support..."
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes 2>/dev/null || {
    echo -e "${YELLOW}Note: QEMU registration may require sudo on first run.${NC}"
    sudo docker run --rm --privileged multiarch/qemu-user-static --reset -p yes
}

echo -e "${GREEN}QEMU setup complete.${NC}"

# -----------------------------------------------------------------------------
# Step 3: Create/use buildx builder
# -----------------------------------------------------------------------------
echo -e "\n${YELLOW}[3/4] Setting up buildx builder...${NC}"

BUILDER_NAME="arm64-builder"

# Check if builder exists
if docker buildx inspect ${BUILDER_NAME} &> /dev/null; then
    echo "Using existing builder: ${BUILDER_NAME}"
else
    echo "Creating new builder: ${BUILDER_NAME}"
    docker buildx create --name ${BUILDER_NAME} --driver docker-container --bootstrap
fi

docker buildx use ${BUILDER_NAME}
echo -e "${GREEN}Builder ready.${NC}"

# -----------------------------------------------------------------------------
# Step 4: Build the image
# -----------------------------------------------------------------------------
echo -e "\n${YELLOW}[4/4] Building image for ${PLATFORM}...${NC}"
echo "Image: ${IMAGE_NAME}:${IMAGE_TAG}"
echo ""

# Build with buildx
# --load: Load image into local docker (only works for single platform)
# --push: Push to registry (use this for multi-platform)
docker buildx build \
    --platform ${PLATFORM} \
    --tag ${IMAGE_NAME}:${IMAGE_TAG} \
    --file ${DOCKERFILE} \
    --load \
    --progress=plain \
    .

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN} Build Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Image built: ${IMAGE_NAME}:${IMAGE_TAG}"
echo ""
echo "To run the container:"
echo "  docker run -it ${IMAGE_NAME}:${IMAGE_TAG}"
echo ""
echo "To run with mounted volume:"
echo "  docker run -it -v \$(pwd)/cases:/home/foam/cases ${IMAGE_NAME}:${IMAGE_TAG}"
echo ""
