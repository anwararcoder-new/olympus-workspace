FROM public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest

ENV JAVA_HOME=/opt/jdk-25
ENV PATH="/opt/jdk-25/bin:${PATH}"
ENV GRADLE_USER_HOME=/opt/gradle-home
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8 TZ=UTC

WORKDIR /app

COPY . .

RUN git config --system --add safe.directory '*' \
 && if [ ! -d .git ]; then git init -q && git add -A \
      && git -c user.name=base -c user.email=base@localhost commit -qm base; fi \
 && mkdir -p "$GRADLE_USER_HOME" \
 && printf '%s\n' \
      'org.gradle.java.installations.paths=/opt/jdk-25' \
      'org.gradle.java.installations.auto-detect=false' \
      'org.gradle.java.installations.auto-download=false' \
      'org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=1g' \
      'org.gradle.daemon=false' \
      'org.gradle.parallel=false' \
      'org.gradle.workers.max=1' \
      'org.gradle.caching=false' \
      'org.gradle.configuration-cache=false' \
      'testHeapMin=512m' \
      'testHeapMax=2g' \
      > "$GRADLE_USER_HOME/gradle.properties"

RUN ./gradlew --no-daemon :sirix-core:classes
RUN ./gradlew --no-daemon :sirix-query:classes
RUN ./gradlew --no-daemon :sirix-rest-api:testClasses

# Spotless ratchets from origin/main; give it that reference at the checked-out commit, and fetch its formatter.
RUN { git rev-parse --verify --quiet refs/remotes/origin/main >/dev/null \
      || git update-ref refs/remotes/origin/main HEAD; } \
 && ./gradlew --no-daemon spotlessCheck

RUN printf '%s\n' \
      'allprojects {' \
      '  tasks.register("resolveAllDependencies") {' \
      '    doLast {' \
      '      configurations.findAll { it.canBeResolved }.each { it.resolve() }' \
      '    }' \
      '  }' \
      '}' \
      > /tmp/resolve-all.gradle \
 && ./gradlew --no-daemon -I /tmp/resolve-all.gradle :sirix-core:resolveAllDependencies \
      :sirix-query:resolveAllDependencies resolveAllDependencies \
 && rm /tmp/resolve-all.gradle \
 && rm -rf "$GRADLE_USER_HOME/daemon" \
 && chmod -R a+rwX /app "$GRADLE_USER_HOME"

CMD ["/bin/bash"]
