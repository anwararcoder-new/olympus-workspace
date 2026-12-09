FROM public.ecr.aws/d3j8x8q7/olympus-base-rust:latest

ENV CARGO_PROFILE_DEV_DEBUG=0 \
    CARGO_PROFILE_TEST_DEBUG=0

WORKDIR /app

COPY . .

RUN cargo fetch --locked

RUN cargo build --locked -p str0m --lib

RUN cargo test --locked -p str0m --lib --tests --no-run

RUN chmod -R a+rwX /app "${CARGO_HOME:-/opt/cargo}"

CMD ["/bin/bash"]
