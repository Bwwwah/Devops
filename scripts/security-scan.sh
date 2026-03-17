#!/bin/bash
set -e

echo "=== Starting Security Scan Pipeline ==="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Scan Terraform files with Checkov
echo -e "${YELLOW}[1/4] Scanning Terraform files with Checkov...${NC}"
checkov -d infrastructure/terraform \
  --output json \
  --quiet \
  --compact \
  > security-report-terraform.json || true

# Scan Ansible files with Checkov
echo -e "${YELLOW}[2/4] Scanning Ansible files with Checkov...${NC}"
checkov -d configuration/ansible \
  --framework ansible \
  --output json \
  --quiet \
  > security-report-ansible.json || true

# Scan Dockerfiles with Checkov
echo -e "${YELLOW}[3/4] Scanning Dockerfiles with Checkov...${NC}"
find . -name "Dockerfile*" -exec checkov -f {} \; \
  --output json \
  > security-report-docker.json || true

# Scan container images with Trivy
echo -e "${YELLOW}[4/4] Scanning container images with Trivy...${NC}"

for image in \
  "cgr.dev/chainguard/prometheus:latest" \
  "grafana/grafana:latest" \
  "jenkins/jenkins:lts"
do
  echo -e "${GREEN}Scanning $image...${NC}"

  filename=$(echo "$image" | tr '/:' '-')

  trivy image \
    --severity HIGH,CRITICAL \
    --format json \
    --output "trivy-${filename}.json" \
    "$image" || true
done

# Generate summary report
echo -e "${GREEN}=== Security Scan Summary ===${NC}"
echo "Reports generated:"

ls -la *security-report*.json trivy-*.json 2>/dev/null || echo "No reports found!"

# Check for critical issues
CRITICAL_COUNT=$(grep -c "CRITICAL" trivy-*.json 2>/dev/null || echo "0")

if [ "$CRITICAL_COUNT" -gt "0" ]; then
  echo -e "${RED}WARNING: $CRITICAL_COUNT critical vulnerabilities found!${NC}"
  exit 1
else
  echo -e "${GREEN}No critical vulnerabilities found.${NC}"
fi
