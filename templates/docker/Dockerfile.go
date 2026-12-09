FROM public.ecr.aws/d3j8x8q7/olympus-base-go:latest

# pin the toolchain the repository's go.mod asks for
ENV GOTOOLCHAIN=go1.XX.Y
ENV GOWORK=off GOPATH=/go GOCACHE=/gocache GOFLAGS=-mod=readonly GOPROXY=off

WORKDIR /app
COPY . .

# fetch every module and compile once, then make the caches and the tree writable for the runtime user
RUN GOPROXY=https://proxy.golang.org,direct go mod download \
    && go build ./...
RUN chmod -R a+rwX /go /gocache /app

CMD ["/bin/bash"]
