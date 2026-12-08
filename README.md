# Continuous Agentic Modernization

This repository contains the demo from the **Microsoft Reactor** session on
continuous agentic modernization.

## Session recording and slides

[![Watch the Microsoft Reactor session on YouTube](https://img.youtube.com/vi/MHWQaoabVkc/maxresdefault.jpg)](https://www.youtube.com/watch?v=MHWQaoabVkc)

**[Watch the session on YouTube](https://www.youtube.com/watch?v=MHWQaoabVkc)**

**[View the slides: Continuous Agentic Modernization (PDF)](Continuous%20Agentic%20Modernization%20%28with%20resources%29.pdf)**

GitHub READMEs do not support embedded YouTube players or PDF viewers with
slide controls. Click the video thumbnail to watch the recording, or open the
PDF above to browse the slides in GitHub's PDF viewer.

## Spring Boot Todo Webapp

A sample todo web application using **Spring Boot 2.7.18**, **Java 8**,
**Spring MVC**, **Thymeleaf**, and **Spring Data JPA / Hibernate** with an
embedded **H2** database. It renders HTML on the server without a JavaScript
framework.

## Requirements

- JDK 8 (or a newer JDK capable of compiling Java 8 source)
- Maven 3.6.3 or newer

## Copilot cloud agent environment

`.github/workflows/copilot-setup-steps.yml` installs Eclipse Temurin JDKs
**8, 11, 17, 21, and 25** and uses Maven **3** preinstalled on the
GitHub-hosted Ubuntu runner. Java 8 is the
default `JAVA_HOME` and `PATH` JDK to preserve the application's legacy baseline.
The setup verifies Maven's major version, every registered JDK's `java` and
`javac`, and the default JDK.

`actions/setup-java` registers all five JDKs in `~/.m2/toolchains.xml`, with
vendor `temurin`, versions `8`, `11`, `17`, `21`, and `25`, and IDs such as
`temurin_21`. Toolchain-aware Maven plugins can select these JDKs using the
Maven Toolchains Plugin; installing them does not change this application's
Java target or automatically enable toolchain selection in `pom.xml`.
To run Maven itself on another installed JDK, set `JAVA_HOME` to that
toolchain's `jdkHome` and prepend `$JAVA_HOME/bin` to `PATH`.

Merge the workflow into `main` to enable it for cloud-agent sessions.
Workflow changes are checked on pull requests and pushes to `main`; it can
also be run manually from **Actions > Copilot Setup Steps** once merged.
See [GitHub's environment customization guide](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/customize-the-agent-environment).

## Run

```sh
mvn spring-boot:run
```

Open <http://localhost:8080>. Add tasks, mark them complete, undo completion,
and delete them. Titles are required and limited to 200 characters.
The page footer displays the running Spring Boot and JDK versions, read at runtime
rather than hard-coded from the build configuration.

Tasks are stored in an **in-memory H2 database**, shared by all visitors, and
reset when the application restarts. Spring Boot configures the data source
and connection pool; Hibernate generates the schema from the `Todo` entity
using `spring.jpa.hibernate.ddl-auto=create-drop`. No external database setup
is required. The JDBC URL and JPA settings are configured in
`src/main/resources/application.properties`.

Open EntityManager in View is disabled: database operations run inside service
transactions rather than during template rendering. Schema creation/drop is
appropriate for this ephemeral sample, not for a persistent production database.

## Test and package

```sh
mvn test
mvn package
java -jar target/todo-webapp-0.0.1-SNAPSHOT.jar
```

Tests run against H2 and Hibernate and cover the todo lifecycle, entity
persistence and reloads, committed service transactions, input validation,
missing tasks, escaped HTML, rendered Thymeleaf pages, and static CSS. Tests
roll back database changes, except the commit test, which deletes its task
afterward.

## Continuous integration

The GitHub Actions workflow in `.github/workflows/ci.yml` runs
`mvn --batch-mode --no-transfer-progress verify` on pushes and pull requests
to `main`. It uses Temurin 8 on Ubuntu, caches Maven dependencies, and builds
the executable JAR while running all tests. It can also be started manually
from the repository's Actions tab. No deployment is configured.

## Continuous modernization

`.github/workflows/modernize.yml` runs Microsoft's
[Modernize CLI](https://github.com/microsoft/modernize-cli) daily at **02:00 UTC**
and on demand, following the
[GitHub Actions integration guide](https://learn.microsoft.com/en-us/azure/developer/github-copilot-app-modernization/modernization-agent/cicd-integration?tabs=github-actions).
Scheduled runs use the CLI's latest supported LTS defaults. Manual runs accept
an `upgrade_target`, such as `Java 21`; `latest` uses the same defaults.
Each run starts from the repository's default branch and passes `--source .`
explicitly to modernize the checked-out application.

Before enabling the workflow:

1. Ensure the token owner has a GitHub Copilot subscription and a PAT authorized
   for Copilot access, as described in the integration guide.
2. Add the PAT as an Actions repository secret named **GH_TOKEN** under
   **Settings > Secrets and variables > Actions**. Do not commit the token.
   Also add **CONTINUOUS_APPMOD_GH_TOKEN**, a dedicated publishing PAT restricted
   to this repository with **Contents** and **Workflows** read/write permissions.
   The workflow fails explicitly if either secret is missing.
3. Merge the workflow into `main` to enable scheduling and manual dispatch.
4. Enable **Settings > Actions > General > Workflow permissions > Allow
   GitHub Actions to create and approve pull requests**. The workflow creates
   PRs but does not approve or merge them.

Run it from **Actions > Continuous modernization > Run workflow**. The workflow
installs the latest stable CLI and Temurin JDKs 8, 11, 17, 21, and 25, with
Java 8 initially active and the other JDKs available as Maven toolchains.
`GH_TOKEN` authenticates the modernization CLI.
`CONTINUOUS_APPMOD_GH_TOKEN` authenticates Git pushes using the GitHub CLI
credential helper; checkout credentials are not persisted. This PAT is needed
because `GITHUB_TOKEN` cannot push changes to workflow files such as `ci.yml`.
The workflow's built-in `GITHUB_TOKEN` uses `pull-requests: write` to open PRs
and `actions: write` to dispatch CI.
Repository or organization policies must permit those operations.

The workflow records the starting revision before invoking the CLI. It
publishes the full net result, including changes already committed by the CLI
and any remaining working-tree changes, as a single commit on a unique
`modernize-upgrade-<run-id>-<attempt>` branch. Only `ci.yml` changes are retained
under `.github/workflows`, allowing the build JDK to follow the upgrade while
protecting the modernization and setup workflows. No branch or PR is created
when there are no net changes relative to the starting revision.

The workflow automatically opens a pull request and includes its link in the
run summary. It explicitly dispatches the build workflow on the result branch
because PRs created with `GITHUB_TOKEN` do not trigger `pull_request` workflows.
It does not approve or merge the PR. If PR creation fails, the job fails and
the summary links to the preserved branch for manual PR creation.
CLI logs and a Git bundle containing local commits, including the original
CLI commits, are uploaded even after failures, when available, and retained
for seven days. Recover commits by cloning the bundle or fetching its refs
into a local repository. Review artifacts before sharing them because they
contain project details and source code.

Review the result and validate the upgraded application before merging.
The baseline build workflow uses Java 8; if an upgrade changes the required
build JDK, verify that CI and the baseline documentation in the result pull
request reflect that change. Installing multiple JDKs here does not itself change the
application's Java target. CLI runs consume the token owner's Copilot usage;
disable the schedule if recurring runs are no longer needed.

## Structure

- `TodoController`: MVC routes and form validation.
- `TodoService`: transactional todo operations and title validation.
- `TodoRepository`: Spring Data JPA repository with ordered reads and
  parameterized JPQL for atomic completion toggles and deletion. Modifying
  queries flush and clear the persistence context to avoid stale entity state.
- `Todo`: JPA entity with database-generated IDs.
- `TodoForm`: validated form input.
- `src/main/resources/templates/index.html`: Thymeleaf page.
- `src/main/resources/static/css/styles.css`: responsive styling.
- `src/main/resources/application.properties`: in-memory database and Hibernate
  schema-generation configuration.

All state-changing routes use POST and successful changes redirect to the
home page to avoid accidental resubmission on refresh.

This intentionally uses the requested legacy stack. Spring Boot 2.x and Java 8
are not recommended defaults for new production systems. This sample has no
authentication or CSRF protection and is intended for local learning, not
public deployment.