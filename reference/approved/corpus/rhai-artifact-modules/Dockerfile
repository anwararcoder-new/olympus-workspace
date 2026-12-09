FROM public.ecr.aws/d3j8x8q7/olympus-base-rust:latest

WORKDIR /app
COPY . .

# Offline runs rebuild the crate as an unprivileged user, so the dependencies
# are compiled here, the crate's own output is dropped (any change to it means
# a rebuild anyway), and that user owns the tree.
RUN cargo fetch \
 && RUSTFLAGS="" cargo build --tests --features internals,grain \
 && cargo clean -p rhai \
 && chown -R 1000:1000 /app \
 && chmod -R a+rwX /app

CMD ["/bin/bash"]
