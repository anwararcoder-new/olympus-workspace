FROM public.ecr.aws/d3j8x8q7/olympus-base-rust:latest

WORKDIR /app
COPY . .

# The tools that the repository's instructions run (AGENTS.md, prqlc/Taskfile.yaml),
# as pinned release binaries checked against their published SHA-256, because the
# image has no network when the tests run. cargo-nextest runs the tests (test.sh and
# `task prqlc:test`), and task runs the documented tasks.
RUN curl --proto '=https' --tlsv1.2 --retry 5 --retry-delay 2 --retry-all-errors -fsSLo /tmp/cargo-nextest.tar.gz \
        https://github.com/nextest-rs/nextest/releases/download/cargo-nextest-0.9.132/cargo-nextest-0.9.132-x86_64-unknown-linux-gnu.tar.gz \
    && echo 'e22f14ecaff5519dbfe521e8717d64e9989648bddc23eb1f71bb0053518a52e7  /tmp/cargo-nextest.tar.gz' \
        | sha256sum -c - \
    && tar --no-same-owner -xzf /tmp/cargo-nextest.tar.gz -C /usr/local/bin \
    && rm -f /tmp/cargo-nextest.tar.gz
RUN curl --proto '=https' --tlsv1.2 --retry 5 --retry-delay 2 --retry-all-errors -fsSLo /tmp/task.tar.gz \
        https://github.com/go-task/task/releases/download/v3.54.0/task_linux_amd64.tar.gz \
    && echo '680859dbb4d881a9c72d4d9a8f510825450849af8567deacd7302c01124416fb  /tmp/task.tar.gz' \
        | sha256sum -c - \
    && tar --no-same-owner -xzf /tmp/task.tar.gz -C /usr/local/bin task \
    && rm -f /tmp/task.tar.gz
# cargo-llvm-cov is the coverage step of `task prqlc:test-all`, which
# `task prqlc:pull-request` runs before returning.
RUN curl --proto '=https' --tlsv1.2 --retry 5 --retry-delay 2 --retry-all-errors -fsSLo /tmp/cargo-llvm-cov.tar.gz \
        https://github.com/taiki-e/cargo-llvm-cov/releases/download/v0.9.1/cargo-llvm-cov-x86_64-unknown-linux-gnu.tar.gz \
    && echo 'b3f68e625481fed9b16444174f3fa5ebcdbde4a1878803a35eabe2dcefcdc41a  /tmp/cargo-llvm-cov.tar.gz' \
        | sha256sum -c - \
    && tar --no-same-owner -xzf /tmp/cargo-llvm-cov.tar.gz -C /usr/local/bin cargo-llvm-cov \
    && rm -f /tmp/cargo-llvm-cov.tar.gz
RUN cargo fetch --locked
# The LLVM tools that cargo-llvm-cov runs, for the toolchain that rust-toolchain.toml
# pins (installed by the fetch above); rustup checks them against the channel manifest.
RUN rustup component add llvm-tools
RUN cargo install --locked cargo-insta@1.49.0
RUN cargo init -q --vcs none --name offline-deps /tmp/offline-deps \
    && cd /tmp/offline-deps \
    && cargo add -q sqlparser_derive@=0.6.0 \
    && cargo fetch \
    && rm -rf /tmp/offline-deps
RUN chmod -R a+rX /opt/cargo /opt/rustup \
    && mkdir -p target \
    && touch prqlc/prqlc/log_test.html prqlc/prqlc/log_test.json \
    && chmod a+rwx target \
    && chmod a+rw prqlc/prqlc/log_test.html prqlc/prqlc/log_test.json \
    && git config --system --add safe.directory /app

CMD ["/bin/bash"]
