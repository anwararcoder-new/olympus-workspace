FROM public.ecr.aws/d3j8x8q7/olympus-base-cpp:latest

WORKDIR /app
COPY . .

# configure + build with memory-sized parallelism (about 2 GB per job); no tests run here
RUN set -eu; \
    JOBS=$(( $(awk '/MemAvailable/ {print $2}' /proc/meminfo) / 2097152 )); [ "$JOBS" -ge 1 ] || JOBS=1; \
    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON; \
    cmake --build build -j "$JOBS"
RUN chmod -R a+rwX /app

CMD ["/bin/bash"]
