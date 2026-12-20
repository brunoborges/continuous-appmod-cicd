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

A sample todo web application using **Spring Boot 4.2.1**, **Java 25**,
**Spring MVC**, **Thymeleaf**, and **Spring Data JPA / Hibernate** with an
embedded **H2** database. It renders HTML on the server without a JavaScript
framework.

## Requirements

- JDK 25 (or a newer JDK capable of compiling the project's Java source)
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
from the repository's Actions tab. Azure deployment runs separately as described
below; the deployment image build also runs the full Maven verification.

## Azure Container Apps deployment

Pushes to `main` trigger `.github/workflows/deploy-azure.yml`, which applies the
versioned Bicep infrastructure, builds and tests the Docker image using Azure
Container Registry Tasks, and rolls out the image by immutable digest. Each build
has a commit/run-specific tag, and a unique revision suffix ensures even a push
that produces an unchanged image requests a fresh rollout. Single-revision mode keeps traffic on the previous
revision until the replacement passes its startup and readiness probes. The
workflow checks revision readiness and the public HTTPS endpoint before reporting
success, and serializes deployments without cancelling an in-progress rollout.
GitHub may coalesce pending runs during rapid pushes; the latest pending commit
is deployed after the current rollout.

This is a Git-driven deployment pipeline, not a continuously reconciling Flux or
Argo controller. Changes to infrastructure and the application take effect on
the next push to `main`; out-of-band drift is not automatically repaired between
runs. ARM deployments use incremental mode, so removing a resource from a
template does not delete it from Azure; resource removal requires an explicit,
reviewed Azure operation. Pull requests compile the Bicep templates without
Azure credentials.

### One-time setup

Requirements: Azure CLI with Bicep (`az bicep install`), GitHub CLI, and `curl`.
Sign in with `az login` and `gh auth login`, then select the intended subscription:

```sh
az account set --subscription '<subscription ID>'
AZURE_RESOURCE_GROUP=rg-continuous-appmod AZURE_LOCATION=eastus \
  bash scripts/bootstrap-azure.sh
```

The bootstrap creates a resource group, Basic-tier registry (admin credentials
disabled), Consumption environment, image-pull identity, and GitHub deployment
identity. It requires permission to create resources and role assignments in the
target resource group, plus permission to manage this repository's Actions
variables. Register `Microsoft.App`, `Microsoft.ContainerRegistry`, and
`Microsoft.ManagedIdentity` resource providers if your subscription has not
already done so. Resources incur Azure charges; one 0.5-vCPU/1-GiB replica stays
running, and ACR storage/builds are billed separately.

GitHub authenticates through OIDC restricted to this repository's `main` branch.
Bootstrap reads GitHub's configured subject prefix, including immutable owner and
repository IDs where enabled, rather than assuming the older name-only format.
For a custom OIDC subject policy, explicitly supply `AZURE_FEDERATED_SUBJECT`
with the exact main-branch subject when bootstrapping.
No Azure password, registry password, or client secret is stored in GitHub.
Bootstrap writes `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
`AZURE_SUBSCRIPTION_ID`, `AZURE_RESOURCE_GROUP`, and `AZURE_FEDERATED_SUBJECT`
as repository variables.
The deployment identity has Contributor only on the dedicated resource group
and AcrPush on its registry; the runtime identity has AcrPull only on the registry.
Treat pushes and workflow edits on `main` as privileged operations, and protect
the branch accordingly. RBAC changes require rerunning the bootstrap with your
own CLI identity; the workflow cannot grant roles.

Merge the Dockerfile, scripts, Bicep files, and workflows into `main` to enable
automatic rollouts. You can also run **Deploy to Azure Container Apps** manually
on `main`. The Actions run summary contains the application URL, revision, and
image digest. For a CLI rollout using the current checkout:

```sh
AZURE_RESOURCE_GROUP=rg-continuous-appmod bash scripts/deploy-azure.sh
```

Bootstrap deploys the current working tree, including uncommitted changes. Normal
Actions builds use the exact checked-out Git commit. To roll back, revert the
offending commit on `main`; this rebuilds and redeploys the reverted desired state.
The Dockerfile now uses Java 25; update both build and runtime images
when a future modernization changes the application's required Java version.

### Demo limitations and operations

The Azure endpoint is publicly reachable over HTTPS with no authentication or
CSRF protection. All visitors share an in-memory H2 database. Every rollout,
restart, or platform reschedule deletes tasks; one replica avoids divergent
databases during steady state, but old and new processes can overlap during
rollout. Do not enter sensitive information or use this configuration for
production. Persistent storage, authentication, and CSRF protection are separate
hardening work.

Logs are routed to Azure Monitor; no Log Analytics workspace or diagnostic
destination is provisioned. For live logs, install the Container Apps CLI
extension if necessary and run:

```sh
az extension add --name containerapp
az containerapp logs show --resource-group rg-continuous-appmod \
  --name todo-webapp --follow
```

To stop charges, disable the deployment workflow and delete the dedicated
resource group in Azure after confirming that no resources in it are needed.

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
The baseline build workflow now targets Java 25; if a future upgrade changes the
required build JDK, verify that CI and the baseline documentation in the result
pull request reflect that change. Installing multiple JDKs here does not itself
change the application's Java target. CLI runs consume the token owner's Copilot
usage; disable the schedule if recurring runs are no longer needed.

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

This intentionally used a legacy stack as the modernization baseline. Spring Boot 2.x
and Java 8 are not recommended defaults for new production systems; this
application has been upgraded to Spring Boot 4.2.1 and Java 25. This sample has
no authentication or CSRF protection and is intended for local learning, not
public production use. The optional Azure configuration above exposes it only
as a disposable demo with these limitations.