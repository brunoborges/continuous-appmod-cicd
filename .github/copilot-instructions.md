# Repository context

`continuous-appmod` contains a sample Java 25 (LTS) todo application built with Spring Boot 4.0.0 (Spring Framework 7.x), Spring MVC, Thymeleaf, Spring Data JPA, Hibernate, and an in-memory H2 database. The application was upgraded from the original Java 8 / Spring Boot 2.7.18 baseline as a modernization sample.

## Application commands and architecture

- Run locally: `mvn spring-boot:run`, then open `http://localhost:8080`.
- Build and run all tests: `mvn verify`.
- Run a single test class: `mvn -Dtest=TodoServiceTest test`.
- Run the packaged application: `java -jar target/todo-webapp-0.0.1-SNAPSHOT.jar`.

Use Java 25-compatible syntax and APIs and `jakarta.persistence` / `jakarta.validation` imports for the current Spring Boot 4.x baseline.

`TodoController` validates `TodoForm` input and delegates to transactional `TodoService` methods. `TodoRepository` persists the `Todo` JPA entity; modifying JPQL queries perform atomic completion toggles and deletion and flush/clear the persistence context. Thymeleaf renders `templates/index.html`, with CSS under `static/css/`.

Hibernate generates the H2 schema with `ddl-auto=create-drop`; tasks disappear on restart. Open EntityManager in View is disabled. Tests use isolated in-memory databases and roll back changes, except the commit test, which explicitly cleans up its task.

Update these instructions as the implementation evolves. Use the implementation and project documentation as the source of truth.

## Copilot cloud agent environment

`.github/workflows/copilot-setup-steps.yml` uses Maven 3 preinstalled on the GitHub-hosted Ubuntu runner and installs Eclipse Temurin JDKs 8, 11, 17, 21, and 25. Java 8 is the default `JAVA_HOME` and `PATH` JDK for the current baseline. All five JDKs are registered in `~/.m2/toolchains.xml` with vendor `temurin`, major-version values (including `8`, not `1.8`), and IDs such as `temurin_21`.

Use toolchain-aware Maven plugins when selecting a different build JDK. To change Maven's own runtime, set `JAVA_HOME` to the selected toolchain's `jdkHome` and prepend `$JAVA_HOME/bin` to `PATH`. Do not change the application's Java target just because newer JDKs are installed.

## Azure deployment

`infra/main.bicep` defines the Container Apps Consumption environment, private ACR, and managed identities. `infra/access.bicep` grants bootstrap-only RBAC; normal deployments must not require role-assignment privileges. `infra/app.bicep` deploys a digest-pinned image with managed-identity image pulls, HTTPS ingress, health probes, and one replica because H2 state is process-local.

`bash scripts/bootstrap-azure.sh` uses the selected Azure CLI subscription to provision resources, deploy the app, and configure GitHub OIDC variables. `.github/workflows/deploy-azure.yml` runs `scripts/deploy-azure.sh` on pushes to `main`. The Docker build runs `mvn verify` before publishing. Keep the Dockerfile build/runtime JDKs consistent with the app baseline when modernizing. Rollouts and restarts lose all tasks; this is a public, unauthenticated demo, not a production deployment.

Use the repository's configured OIDC subject prefix when creating Azure trust; new GitHub repositories include immutable owner/repository IDs. Persist the exact main-branch subject in `AZURE_FEDERATED_SUBJECT` so routine Bicep deployments preserve that trust.
