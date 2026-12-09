FROM public.ecr.aws/d3j8x8q7/olympus-base-cpp:latest

WORKDIR /app

COPY . .

RUN export DEBIAN_FRONTEND=noninteractive \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates cmake curl default-jdk-headless \
        git gnupg libssl-dev make ninja-build python3 \
    && . /etc/os-release \
    && release="" \
    && cxx="$(for v in 14 13; do \
        apt-cache policy "gcc-$v" "g++-$v" | grep -c 'Candidate: [0-9]' | grep -qx 2 && echo "$v" && break; \
        done; true)" \
    && if [ -z "$cxx" ] && [ "$ID" = ubuntu ]; then \
        apt-get install -y --no-install-recommends software-properties-common \
        && add-apt-repository -y ppa:ubuntu-toolchain-r/test \
        && apt-get update \
        && cxx=13; \
    fi \
    && if [ -z "$cxx" ] && [ "$ID" = debian ]; then \
        echo "deb http://deb.debian.org/debian trixie main" > /etc/apt/sources.list.d/trixie.list \
        && printf 'Package: *\nPin: release n=trixie\nPin-Priority: 100\n' > /etc/apt/preferences.d/trixie \
        && apt-get update \
        && cxx=14 \
        && release="-t trixie"; \
    fi \
    && if [ -z "$cxx" ]; then echo "no g++ 13 or newer available on $PRETTY_NAME"; exit 1; fi \
    && apt-get install -y --no-install-recommends $release "gcc-$cxx" "g++-$cxx" \
    && ln -sf "/usr/bin/gcc-$cxx" /usr/local/bin/gcc \
    && ln -sf "/usr/bin/gcc-$cxx" /usr/local/bin/cc \
    && ln -sf "/usr/bin/g++-$cxx" /usr/local/bin/g++ \
    && ln -sf "/usr/bin/g++-$cxx" /usr/local/bin/c++ \
    && rm -rf /var/lib/apt/lists/*

RUN printf '#include <format>\nint main() { return std::format("{}", 0).size() == 1 ? 0 : 1; }\n' \
        | c++ -std=c++20 -x c++ - -o /tmp/format_check \
    && /tmp/format_check \
    && rm /tmp/format_check \
    && c++ --version | head -1

RUN curl -fsSL -o scripts/antlr4/antlr4.jar \
        https://www.antlr.org/download/antlr-4.13.1-complete.jar \
    && echo "bc13a9c57a8dd7d5196888211e5ede657cb64a3ce968608697e4f668251a8487  scripts/antlr4/antlr4.jar" \
        | sha256sum -c -

RUN if [ ! -f dataset/tinysnb/schema.cypher ]; then \
        rm -rf dataset \
        && mkdir dataset \
        && git -C dataset init -q \
        && git -C dataset fetch -q --depth 1 https://github.com/ladybugdb/dataset.git \
            cf50d1a9a530ee807491d350351bf954e75f4a1e \
        && git -C dataset checkout -q FETCH_HEAD \
        && rm -rf dataset/.git; \
    fi

RUN cmake -S . -B build/release -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTS=TRUE \
        -DBUILD_SHELL=FALSE -DBUILD_SINGLE_FILE_HEADER=FALSE -DENABLE_BACKTRACES=FALSE \
        "-DCMAKE_CXX_FLAGS_RELEASE=-O0 -DNDEBUG" \
    && cmake -S . -B build/release -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    && mem_kb="$(awk '/MemAvailable/ {print $2}' /proc/meminfo)" \
    && limit="$(cat /sys/fs/cgroup/memory.max /sys/fs/cgroup/memory/memory.limit_in_bytes 2>/dev/null \
        | grep -m1 -E '^[0-9]+$' || true)" \
    && if [ -n "$limit" ] && [ "$((limit / 1024))" -lt "$mem_kb" ]; then mem_kb="$((limit / 1024))"; fi \
    && jobs="$((mem_kb / 2000000))" \
    && if [ "$jobs" -lt 1 ]; then jobs=1; fi \
    && if [ "$jobs" -gt "$(nproc)" ]; then jobs="$(nproc)"; fi \
    && { cmake --build build/release --target e2e_test -j"$jobs" \
        || cmake --build build/release --target e2e_test -j1; } \
    && chmod -R a+rwX /app

CMD ["/bin/bash"]
