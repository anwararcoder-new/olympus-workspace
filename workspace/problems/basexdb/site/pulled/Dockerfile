FROM public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest

# The base image ships Temurin 25.0.3+9 in /opt/jdk-25 and Maven 3.9.9; its default java is OpenJDK 17, which is
# below the project's minimum (enforcer: Java [21,)). BaseX CI builds and tests on Temurin 21 and 25.
ENV JAVA_HOME=/opt/jdk-25
ENV PATH="/opt/jdk-25/bin:${PATH}"
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8 TZ=UTC

# One shared local repository for every user, so the non-root runtime user finds the warmed cache.
RUN [ -x "${JAVA_HOME}/bin/javac" ] && java -version && mvn -v \
 && MAVEN_CONF="$(dirname "$(readlink -f "$(command -v mvn)")")/../conf/settings.xml" \
 && sed -i 's|<!-- localRepository|<localRepository>/opt/m2</localRepository>\n  <!-- localRepository|' "$MAVEN_CONF" \
 && grep -q '<localRepository>/opt/m2</localRepository>' "$MAVEN_CONF" \
 && mkdir -p /opt/m2

WORKDIR /app
COPY . .

# Git checks repository ownership: trust only the repository in /app.
RUN git config --system --add safe.directory /app

# Compile main and test sources (no test execution) and resolve everything basex-core's test run needs offline.
# Surefire resolves its JUnit Platform provider and launcher lazily, so they are fetched explicitly.
RUN mvn -B -ntp -pl basex-core -am test-compile \
 && mvn -B -ntp -pl basex-core dependency:go-offline \
 && mvn -B -ntp dependency:get -Dartifact=org.apache.maven.surefire:surefire-junit-platform:3.6.1 \
 && mvn -B -ntp dependency:get -Dartifact=org.junit.platform:junit-platform-launcher:6.1.3 \
 && mvn -o -B -ntp -pl basex-core test-compile

# Drop the root-owned build output: the runtime user rebuilds it offline from /opt/m2 (copying resources onto files it
# does not own fails with "Operation not permitted"), and patched sources never meet stale classes.
# Only the runtime user (uid 1000) gets write access to the sources and the shared local repository.
RUN find /app -name target -type d -prune -exec rm -rf {} + \
 && chown -R 1000:1000 /app /opt/m2

CMD ["/bin/bash"]
