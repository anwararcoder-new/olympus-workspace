FROM public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest

ENV GRADLE_USER_HOME=/opt/gradle-home
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8 TZ=UTC

WORKDIR /app

COPY . .

RUN git config --system --add safe.directory '*' \
 && if [ ! -d .git ]; then git init -q && git add -A \
      && git -c user.name=base -c user.email=base@localhost commit -qm base; fi \
 && mkdir -p "$GRADLE_USER_HOME" \
 && printf '%s\n' \
      'org.gradle.daemon=false' \
      'org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=1g' \
      'org.gradle.caching=false' \
      > "$GRADLE_USER_HOME/gradle.properties"

# geode-core's build looks up a JDK download URL while it configures the upgrade tests unless the
# archives are already there; empty placeholders let the build configure offline.
RUN mkdir -p geode-core/build \
 && touch geode-core/build/jdk8u265.tar.gz geode-core/build/jdk8u272.tar.gz

RUN ./gradlew --no-daemon -x javadoc :geode-core:compileIntegrationTestJava :geode-lucene:compileJava

# Download everything the geode-core and geode-lucene integration tests need at run time, without
# running any.
RUN printf '%s\n' \
      'allprojects { p ->' \
      '  if (p.path == ":geode-core" || p.path == ":geode-lucene") {' \
      '    p.tasks.register("resolveTestDependencies") {' \
      '      doLast {' \
      '        ["runtimeClasspath", "compileClasspath",' \
      '         "integrationTestRuntimeClasspath", "integrationTestCompileClasspath"].each {' \
      '          p.configurations.getByName(it).resolve()' \
      '        }' \
      '      }' \
      '    }' \
      '  }' \
      '}' \
      > /tmp/resolve-test.gradle \
 && ./gradlew --no-daemon -I /tmp/resolve-test.gradle :geode-core:resolveTestDependencies \
      :geode-lucene:resolveTestDependencies \
 && rm /tmp/resolve-test.gradle \
 && rm -rf "$GRADLE_USER_HOME/daemon" \
 && chmod -R a+rwX /app "$GRADLE_USER_HOME"

CMD ["/bin/bash"]
