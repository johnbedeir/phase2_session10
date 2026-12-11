#!/bin/bash
set -euxo pipefail

dnf install --assumeyes docker
systemctl enable --now docker
systemctl enable --now amazon-ssm-agent
