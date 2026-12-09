FROM public.ecr.aws/d3j8x8q7/olympus-base-go:latest

ENV GOTOOLCHAIN=go1.26.0
ENV GOWORK=off
ENV GOPATH=/go
ENV GOCACHE=/gocache

WORKDIR /app
COPY . .

# vendor and build the packages, then make the caches and the work tree
# writable for the non-root user, so the graded run builds and tests offline.
RUN go mod vendor \
    && go build -mod=vendor ./... \
    && chmod -R a+rwX /go /gocache /app

ENV GOFLAGS=-mod=vendor

CMD ["/bin/bash"]
