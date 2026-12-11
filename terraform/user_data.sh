#!/bin/bash
set -euxo pipefail

dnf install --assumeyes docker
systemctl enable --now docker
usermod --append --groups docker ec2-user
