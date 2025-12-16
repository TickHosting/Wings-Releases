# Wings Update Guide

## Automatic Release Process

The project uses GitHub Actions to automatically build and release Wings when you push a new tag.

### Creating a New Release

1. Create and push a new tag:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

2. GitHub Actions will automatically:
   - Build Wings for AMD64 and ARM64 architectures
   - Generate SHA256 checksums
   - Create a GitHub release with binaries attached

## Updating Wings on Servers

### Quick Update Command (One-liner)

For a quick manual update on any server:

```bash
systemctl stop wings && curl -L -o /usr/local/bin/wings "https://github.com/TickHosting/Wings-Releases/releases/latest/download/wings_linux_$([[ "$(uname -m)" == "x86_64" ]] && echo "amd64" || echo "arm64")" && chmod u+x /usr/local/bin/wings && systemctl start wings
```

### Automated Update Script (Recommended)

For a safer update with backup and rollback capabilities, use the provided script:

1. **Download the update script:**
   ```bash
   curl -L -o /usr/local/bin/update-wings https://raw.githubusercontent.com/TickHosting/Wings-Releases/main/update-wings.sh
   chmod +x /usr/local/bin/update-wings
   ```

2. **Run the update:**
   ```bash
   sudo update-wings
   ```

The script provides:
- ✅ Architecture detection (AMD64/ARM64)
- ✅ Current version detection
- ✅ Checksum verification
- ✅ Automatic backup of old binary
- ✅ Service stop/start
- ✅ Rollback on failure
- ✅ Colored output for easy reading

### Update Multiple Servers

To update Wings across multiple servers, you can use a simple loop:

```bash
# Update multiple servers via SSH
for server in server1.example.com server2.example.com server3.example.com; do
    echo "Updating $server..."
    ssh root@$server 'bash -s' < /usr/local/bin/update-wings
done
```

Or with the one-liner:

```bash
for server in server1.example.com server2.example.com server3.example.com; do
    echo "Updating $server..."
    ssh root@$server 'systemctl stop wings && curl -L -o /usr/local/bin/wings "https://github.com/TickHosting/Wings-Releases/releases/latest/download/wings_linux_$([[ "$(uname -m)" == "x86_64" ]] && echo "amd64" || echo "arm64")" && chmod u+x /usr/local/bin/wings && systemctl start wings'
done
```

## Version-Specific Updates

To update to a specific version instead of the latest:

```bash
VERSION="v1.0.0"
systemctl stop wings && curl -L -o /usr/local/bin/wings "https://github.com/TickHosting/Wings-Releases/releases/download/$VERSION/wings_linux_$([[ "$(uname -m)" == "x86_64" ]] && echo "amd64" || echo "arm64")" && chmod u+x /usr/local/bin/wings && systemctl start wings
```

## Verification

After updating, verify the installation:

```bash
wings --version
systemctl status wings
```
