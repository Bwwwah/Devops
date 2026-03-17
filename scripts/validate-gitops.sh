#!/bin/bash

echo "
=== GitOps Validation ===
"

# 1️⃣ Check Git status
echo "1. Checking Git status..."
if [ -z "$(git status --porcelain)" ]; then
    echo "✔ Working directory clean"
else
    echo "⚠️ Uncommitted changes detected"
    git status --short
fi

# 2️⃣ Validate Terraform
echo "2. Validating Terraform..."
cd infrastructure/terraform || exit 1
terraform fmt -check
terraform validate
cd ../.. || exit 1

# 3️⃣ Validate Ansible
echo "3. Validating Ansible..."
ansible-playbook configuration/ansible/playbook.yml --syntax-check

# 4️⃣ Check Docker resources
echo "4. Checking Docker resources..."
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
docker network ls | grep monitoring || echo "No monitoring network found"
docker volume ls | grep -E "prometheus|grafana" || echo "No monitoring volumes found"

echo "
=== Validation Complete ===
"
