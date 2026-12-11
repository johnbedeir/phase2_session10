#!/bin/bash
set -euxo pipefail

dnf install --assumeyes docker gzip jq krb5-libs libicu openssl-libs tar zlib
systemctl enable --now docker

useradd --create-home github-runner
usermod --append --groups docker github-runner

RUNNER_VERSION="$(
  curl --fail --silent https://api.github.com/repos/actions/runner/releases/latest \
    | jq --raw-output '.tag_name | ltrimstr("v")'
)"

cd /home/github-runner
curl --fail --location --output actions-runner.tar.gz \
  "https://github.com/actions/runner/releases/download/v$${RUNNER_VERSION}/actions-runner-linux-x64-$${RUNNER_VERSION}.tar.gz"
tar --extract --gzip --file actions-runner.tar.gz
chown --recursive github-runner:github-runner /home/github-runner

sudo --user github-runner ./config.sh \
  --unattended \
  --url "${github_repository_url}" \
  --token "${github_runner_token}" \
  --name session10-ec2 \
  --labels session10 \
  --replace

./svc.sh install github-runner
./svc.sh start
