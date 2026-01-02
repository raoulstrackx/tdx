#!/bin/bash -ex
repo_root=$(readlink -f $(dirname "${BASH_SOURCE[0]}")/..)
cd "${repo_root}"

echo "== Creating TD image =="
pushd guest-tools
rm -f tdx-guest-ubuntu-24.04-generic.qcow2  ubuntu-24.04-server-cloudimg-amd64.img || true
sudo ./image/create-td-image.sh -v 24.04
sudo virt-customize \
    -a ./image/tdx-guest-ubuntu-24.04-generic.qcow2 \
    --run-command 'git clone https://github.com/raoulstrackx/vsock-rs.git --branch raoul/rte-658-echo_server_and_client' \
    --run-command 'pushd vsock-rs/echo_client; cargo build --release; popd;' \
    --run-command 'wget https://github.com/canonical/tdx/archive/refs/tags/3.3.tar.gz' \
    --run-command 'tar xvf 3.3.tar.gz' \
    --run-command './tdx-3.3/setup-tdx-guest.sh'
popd

echo "== Launching image =="
pushd guest-tools
./run_td
popd

echo "To stop TD, run: ${repo_root}/guest-tools/run_td --clean"
