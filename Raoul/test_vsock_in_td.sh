#!/bin/bash -ex
repo_root=$(readlink -f $(dirname "${BASH_SOURCE[0]}")/..)
cd "${repo_root}"

echo "== Building vsock test tools =="
tmp=$(mktemp -d)
pushd ${tmp}
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs -o rustup.sh
chmod u+x rustup.sh
./rustup.sh -y
source "$HOME/.cargo/env"

git clone https://github.com/raoulstrackx/vsock-rs.git --branch raoul/rte-658-echo_server_and_client
pushd vsock-rs
pushd echo_client
cargo build --release --target x86_64-unknown-linux-gnu
popd

pushd echo_server
cargo build --release --target x86_64-unknown-linux-gnu
popd
popd
popd

echo "== Creating TD image =="
pushd guest-tools
rm -f tdx-guest-ubuntu-24.04-generic.qcow2  ubuntu-24.04-server-cloudimg-amd64.img || true
rm -f image/tdx-guest-ubuntu-24.04-generic.qcow2  image/ubuntu-24.04-server-cloudimg-amd64.img || true
sudo ./image/create-td-image.sh -v 24.04
sudo virt-customize \
    -a ./tdx-guest-ubuntu-24.04-generic.qcow2 \
    --run-command 'wget https://github.com/canonical/tdx/archive/refs/tags/3.3.tar.gz' \
    --run-command 'tar xvf 3.3.tar.gz' \
    --run-command './tdx-3.3/setup-tdx-guest.sh' \
    --copy-in "${tmp}/vsock-rs/echo_client/target/x86_64-unknown-linux-gnu/release/echo_client:/root/"
pushd image
ln -s ../tdx-guest-ubuntu-24.04-generic.qcow2
popd
popd

echo "== Launching image =="
pushd guest-tools
sudo ./run_td
popd

echo "To run the vsock client, execute './echo_client --cid 2 --port 10000 hello' in the TD"
echo "To stop TD, run: ${repo_root}/guest-tools/run_td --clean"
echo "Starting vsock server on host:"
${tmp}/vsock-rs/echo_server/target/x86_64-unknown-linux-gnu/release/echo_server --listen 10000

