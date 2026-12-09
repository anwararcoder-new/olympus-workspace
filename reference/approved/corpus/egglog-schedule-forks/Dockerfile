FROM public.ecr.aws/d3j8x8q7/olympus-base-rust:latest

RUN rustup toolchain install 1.98.1 --profile minimal && \
    rustup default 1.98.1 && \
    cargo install cargo-nextest --locked --version 0.9.144

WORKDIR /app

COPY . .

ENV CARGO_PROFILE_RELEASE_DEBUG_ASSERTIONS=true

RUN rustup toolchain install 1.91.0 --profile minimal --component rustfmt --component clippy && \
    cargo build --release --workspace --tests --bins

ENV CARGO_NET_OFFLINE=true

RUN chmod -R a+rwX "${RUSTUP_HOME:?}" "${CARGO_HOME:?}" /app

CMD ["/bin/bash"]
