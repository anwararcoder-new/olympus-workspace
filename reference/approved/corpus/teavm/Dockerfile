FROM public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest

ENV GRADLE_USER_HOME=/opt/gradle-home
ENV GRADLE_OPTS="-Dorg.gradle.daemon=false -Dfile.encoding=UTF-8"
ENV JAVA_HOME=/opt/jdk-25
ENV PATH="/opt/jdk-25/bin:${PATH}"
ENV HOME=/home/olympus

WORKDIR /app
COPY . .

RUN [ -x "${JAVA_HOME}/bin/javac" ] && java -version && node --version

RUN printf '%s\n' \
      '// Build-time only. Resolves every classpath the graded run needs, so that the run itself never' \
      '// reaches the network. Passed with -I at image build time; it is not part of the project.' \
      'def wanted = ["compileClasspath", "runtimeClasspath", "testCompileClasspath", "testRuntimeClasspath"]' \
      'allprojects { project ->' \
      '  project.tasks.register("warmClasspaths") {' \
      '    notCompatibleWithConfigurationCache("resolves configurations at execution time")' \
      '    doLast {' \
      '      wanted.each { name ->' \
      '        def configuration = project.configurations.findByName(name)' \
      '        if (configuration != null && configuration.canBeResolved) {' \
      '          try {' \
      '            configuration.resolve()' \
      '          } catch (Exception e) {' \
      '            logger.lifecycle("warmClasspaths: skipped ${project.path}:${name}: ${e.message}")' \
      '          }' \
      '        }' \
      '      }' \
      '    }' \
      '  }' \
      '}' \
      > /opt/warmup.init.gradle

RUN chmod +x gradlew \
    && ok=0 \
    && for i in 1 2; do \
           if ./gradlew --no-daemon --console=plain -v; then ok=1; break; fi; \
           echo "gradle wrapper attempt $i failed, retrying"; sleep 5; \
       done \
    && [ "$ok" = 1 ]

RUN ok=0 \
    && for i in 1 2; do \
           if ./gradlew --no-daemon --console=plain --no-configuration-cache \
                  -I /opt/warmup.init.gradle -Pteavm.localNodeJS=true \
                  -Pteavm.tests.js=false -Pteavm.tests.wasm-gc=false -Pteavm.tests.c=false \
                  -Pteavm.tests.optimized=false -Pteavm.tests.jvm=false \
                  :core:testClasses :tests:testClasses \
                  :core:warmClasspaths :tests:warmClasspaths; \
           then ok=1; break; fi; \
           echo "gradle warm-up attempt $i failed, retrying"; sleep 5; \
       done \
    && [ "$ok" = 1 ]

RUN ./gradlew --no-daemon --console=plain --offline --no-configuration-cache \
        -I /opt/warmup.init.gradle -Pteavm.localNodeJS=true \
        -Pteavm.tests.js=false -Pteavm.tests.wasm-gc=false -Pteavm.tests.c=false \
        -Pteavm.tests.optimized=false -Pteavm.tests.jvm=false \
        :core:testClasses :tests:testClasses :core:warmClasspaths :tests:warmClasspaths

RUN rm -rf "${GRADLE_USER_HOME}/daemon" \
    && mkdir -p /home/olympus \
    && chmod -R a+rwX /app "${GRADLE_USER_HOME}" /home/olympus \
    && chmod 755 /app/gradlew

CMD ["/bin/bash"]
