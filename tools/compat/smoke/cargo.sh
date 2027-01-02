# needs: gcc
export CARGO_HOME=$PWD/home
cargo new --vcs none demo
cd demo
cargo run --offline | grep -x 'Hello, world!'
