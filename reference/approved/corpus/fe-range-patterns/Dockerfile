FROM public.ecr.aws/d3j8x8q7/olympus-base-rust:latest

RUN if ! command -v curl >/dev/null || ! command -v xz >/dev/null; then \
        apt-get update && \
        apt-get install -y --no-install-recommends ca-certificates curl xz-utils && \
        rm -rf /var/lib/apt/lists/*; \
    fi && \
    curl -fsSL https://nodejs.org/dist/v20.20.2/node-v20.20.2-linux-x64.tar.xz -o /tmp/node.tar.xz && \
    echo "df770b2a6f130ed8627c9782c988fda9669fa23898329a61a871e32f965e007d  /tmp/node.tar.xz" | sha256sum -c - && \
    tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 --no-same-owner && \
    rm /tmp/node.tar.xz

RUN rustup toolchain install 1.98.1 --profile minimal && \
    rustup default 1.98.1 && \
    cargo install cargo-nextest --locked --version 0.9.144

WORKDIR /app

COPY . .

RUN cd crates/tree-sitter-fe && \
    npm ci --ignore-scripts && \
    npm rebuild tree-sitter-cli && \
    npx tree-sitter generate --abi=14

RUN cargo build --workspace --exclude fe-bench --features fe/cranelift,fe/wasm --tests --bins

ENV CARGO_NET_OFFLINE=true

RUN chmod -R a+rwX "${RUSTUP_HOME:?}" "${CARGO_HOME:?}" /app

CMD ["/bin/bash"]
