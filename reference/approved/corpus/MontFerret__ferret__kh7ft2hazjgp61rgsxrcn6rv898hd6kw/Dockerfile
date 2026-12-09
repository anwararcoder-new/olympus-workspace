FROM public.ecr.aws/d3j8x8q7/olympus-base-go:latest

WORKDIR /app

# Go's caches live in fixed, shared directories rather than a home directory,
# since the tests may run as another user and there is no network once the
# image is built. go.mod asks for Go 1.26.0: if the image's Go is older, the
# matching toolchain is fetched into the module cache at build time.
ENV GOPATH=/go \
    GOMODCACHE=/go/pkg/mod \
    GOCACHE=/go/cache \
    GOFLAGS=-mod=readonly \
    GOTOOLCHAIN=auto

COPY go.mod go.sum ./
RUN go mod download

# test.sh turns the output of go test into a JUnit report with this tool.
RUN GOBIN=/usr/local/bin go install github.com/jstemmer/go-junit-report/v2@v2.1.0

COPY . .

# Building once fills the build cache, and the tests write into both trees.
RUN go build ./... && chmod -R a+rwX /go /app

CMD ["/bin/bash"]
