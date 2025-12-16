#!/bin/bash
# Wings Update Script for TickHosting
# This script automatically updates Wings to the latest release

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
REPO="TickHosting/Wings-Releases"
INSTALL_PATH="/usr/local/bin/wings"
SERVICE_NAME="wings"

echo -e "${GREEN}=== Wings Update Script ===${NC}"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}Error: This script must be run as root${NC}" 
   exit 1
fi

# Detect architecture
ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
    BINARY_NAME="wings_linux_amd64"
elif [[ "$ARCH" == "aarch64" ]] || [[ "$ARCH" == "arm64" ]]; then
    BINARY_NAME="wings_linux_arm64"
else
    echo -e "${RED}Error: Unsupported architecture: $ARCH${NC}"
    exit 1
fi

echo -e "Detected architecture: ${GREEN}$ARCH${NC} (using $BINARY_NAME)"

# Check current version
if [[ -f "$INSTALL_PATH" ]]; then
    CURRENT_VERSION=$($INSTALL_PATH --version 2>/dev/null | head -n1 || echo "unknown")
    echo -e "Current version: ${YELLOW}$CURRENT_VERSION${NC}"
fi

# Get latest version
echo "Fetching latest release information..."
LATEST_VERSION=$(curl -s "https://api.github.com/repos/$REPO/releases/latest" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')

if [[ -z "$LATEST_VERSION" ]]; then
    echo -e "${RED}Error: Could not fetch latest version${NC}"
    exit 1
fi

echo -e "Latest version: ${GREEN}$LATEST_VERSION${NC}"

# Download URL
DOWNLOAD_URL="https://github.com/$REPO/releases/download/$LATEST_VERSION/$BINARY_NAME"
CHECKSUM_URL="https://github.com/$REPO/releases/download/$LATEST_VERSION/$BINARY_NAME.sha256"

# Create temporary directory
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

echo "Downloading Wings $LATEST_VERSION..."
if ! curl -L -f -o "$TMP_DIR/wings" "$DOWNLOAD_URL"; then
    echo -e "${RED}Error: Failed to download Wings${NC}"
    exit 1
fi

# Download and verify checksum
echo "Verifying checksum..."
if curl -L -f -o "$TMP_DIR/wings.sha256" "$CHECKSUM_URL" 2>/dev/null; then
    cd "$TMP_DIR"
    if sha256sum -c wings.sha256 2>/dev/null; then
        echo -e "${GREEN}✓ Checksum verified${NC}"
    else
        echo -e "${YELLOW}⚠ Checksum verification failed, continuing anyway...${NC}"
    fi
    cd - > /dev/null
else
    echo -e "${YELLOW}⚠ Checksum file not available, skipping verification${NC}"
fi

# Stop Wings service
echo "Stopping Wings service..."
if systemctl is-active --quiet "$SERVICE_NAME"; then
    systemctl stop "$SERVICE_NAME"
    echo -e "${GREEN}✓ Service stopped${NC}"
else
    echo -e "${YELLOW}⚠ Service was not running${NC}"
fi

# Backup old binary
if [[ -f "$INSTALL_PATH" ]]; then
    BACKUP_PATH="${INSTALL_PATH}.backup.$(date +%Y%m%d-%H%M%S)"
    cp "$INSTALL_PATH" "$BACKUP_PATH"
    echo -e "${GREEN}✓ Old binary backed up to $BACKUP_PATH${NC}"
fi

# Install new binary
echo "Installing new binary..."
mv "$TMP_DIR/wings" "$INSTALL_PATH"
chmod u+x "$INSTALL_PATH"
echo -e "${GREEN}✓ Binary installed${NC}"

# Start Wings service
echo "Starting Wings service..."
systemctl start "$SERVICE_NAME"

# Wait a moment and check if service is running
sleep 2
if systemctl is-active --quiet "$SERVICE_NAME"; then
    echo -e "${GREEN}✓ Service started successfully${NC}"
    NEW_VERSION=$($INSTALL_PATH --version 2>/dev/null | head -n1 || echo "unknown")
    echo -e "New version: ${GREEN}$NEW_VERSION${NC}"
else
    echo -e "${RED}✗ Service failed to start${NC}"
    echo "Restoring backup..."
    if [[ -f "$BACKUP_PATH" ]]; then
        mv "$BACKUP_PATH" "$INSTALL_PATH"
        systemctl start "$SERVICE_NAME"
        echo -e "${YELLOW}Rolled back to previous version${NC}"
    fi
    exit 1
fi

echo -e "${GREEN}=== Update completed successfully ===${NC}"
