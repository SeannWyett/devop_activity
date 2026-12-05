Project Title: DevOps-Lab-1
Description: Establishing a laravel project and map its devops workflow
Students:
Seann Wyett Larga
Mark Llorca
BSIT 4-3

Software requirement: Laravel Installed, VS code installed(IDE)
Laravel installation instructions

1. Clone the Repository and Navigate to It
   git clone <repository-url>
   cd <project-folder-name>
2. Install PHP Dependencies
   composer install
3. Setup .env configurations
4. Configure database
5. Run database migrations
6. start development server
   php artisan serve

Database name: laravel_request_system
Database import instructions
Step 1: Configure Environment Variables
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=your_database_name
DB_USERNAME=root
DB_PASSWORD=your_password
Step 2: Create the Database
CREATE DATABASE your_database_name;
Step 3: Import the .sql File
mysql -u root -p your_database_name < /path/to/your-file.sql
Step 4: Verify the Connection
php artisan db:show

Commands neededd to run the project
composer install

Github repo link:
https://github.com/SeannWyett/devop_activity.git

## Request Data Model

The project contains a `requests` table for storing request information.

### Request Fields

- id - Unique request number
- requester_name - Name of the requester
- requester_email - Requester's email address
- item_name - Requested item or service
- quantity - Number of items requested
- purpose - Reason for the request
- status - Current request status; defaults to pending
- created_at - Request creation timestamp
- updated_at - Request update timestamp

### Migration

Run the following command to create the requests table:

php artisan migrate

### Verify Migration

Check the migration status using:

php artisan migrate:status

The requests table can also be inspected using phpMyAdmin.

## User Stories

### Requester

As a requester, I want to submit a request with my name, email, requested item, quantity, and purpose so that my request can be properly recorded.

### Staff Reviewer

As a staff reviewer, I want to see the request details and status so that I can identify requests that are still pending.

### Record Keeper

As a record keeper, I want requests to have creation and update timestamps so that I can track when request records were created or modified.

### Testing

Run the Laravel tests using:

```bash
php artisan test
```

Security tests include:

- Students can only access their own requests.
- Students cannot access another student's request.
- Admins can access all requests.
- Students cannot update request status.
- Invalid input is rejected.
- CSRF-protected requests reject invalid or missing CSRF tokens.
- User-submitted protected fields cannot change ownership or privileges.

### Dependency Audit

Run:

```bash
composer audit
```

The result should be recorded here:

```text
No security vulnerability advisories found.
```

## Laboratory 3 Verification

Verification instruction: Test student ownership and deny access to another student's request.
Verification instruction: Test administrator access and administrator-only status updates.

# Lab 4 — Docker Containerization

## 1. Project Overview

This laboratory containerizes the Laravel Request System using Docker Compose. The application uses separate containers for the web server, Laravel application, and MySQL database.

The purpose is to provide a consistent environment, simplify application startup, keep database records persistent, and apply basic container security practices.

## 2. Docker Architecture

The project contains three main services:

| Service | Image / Configuration    | Responsibility                                                                  |
| ------- | ------------------------ | ------------------------------------------------------------------------------- |
| `web`   | Nginx                    | Receives browser requests and forwards PHP requests to the Laravel application. |
| `app`   | Custom PHP/Laravel image | Runs the Laravel application and Artisan commands.                              |
| `db`    | MySQL 8.4                | Stores application records in a persistent database volume.                     |

### Architecture Diagram

```text
Browser
   |
   | http://127.0.0.1:8080
   v
+------------------+
|   web (Nginx)    |
|   Port 8080:80   |
+------------------+
   |
   | FastCGI
   v
+------------------+
| app (Laravel)    |
| PHP-FPM :9000    |
+------------------+
   |
   | MySQL connection
   v
+------------------+
| db (MySQL 8.4)   |
| Internal :3306   |
+------------------+
   |
   v
  db_data
 (named volume)
```

The services communicate through the Docker Compose network. The MySQL database does not publish its ports to the host. The named volume `db_data` stores database data independently of the application container.

## 3. Requirements

Install the following software before running the project:

- Docker Desktop
- Docker Compose
- Git
- A web browser

## 4. Environment Configuration

The project uses `.env.container` for private container environment settings. The example file `.env.container.example` provides a template without real credentials.

### Setup

1. Make sure Docker Desktop is running.
2. Create `.env.container` from the example file if it does not already exist.
3. Edit `.env.container` and provide the required local application and database settings.
4. Set the database password variables required by `compose.yaml` in your terminal or local environment.

Example PowerShell commands for the current terminal session:

```powershell
$env:DB_PASSWORD = "your-local-database-password"
$env:DB_ROOT_PASSWORD = "your-local-root-password"
```

Use your actual local values, and never commit real passwords to GitHub.

Confirm that the real environment file is ignored:

```powershell
git check-ignore .env.container
```

Expected result: `.env.container` is listed as an ignored file.

## 5. Build and Start the Containers

Run these commands from the project directory.

### Validate the Compose configuration

```powershell
docker compose config --quiet
```

If the command returns without an error, the Compose configuration passes this validation.

### Build and start the services

```powershell
docker compose up -d --build
```

### Check the running services

```powershell
docker compose ps
```

The `app` and `db` services should become healthy, and the `web` service should be running.

### Access the application

Open the following address in a browser:

http://127.0.0.1:8080

## 6. Database Migrations

Migrations create or update the database tables required by Laravel.

Before running migrations, ensure the database container is healthy and the application is configured to connect to the correct database.

Check the migration status:

```powershell
docker compose exec app php artisan migrate:status
```

Run any pending migrations:

```powershell
docker compose exec app php artisan migrate --force
```

The `--force` option allows migrations to run in a production-mode Laravel environment. Review pending migrations before applying them.

**Important:** Do not use `php artisan migrate:fresh` for this persistence exercise. It drops existing tables and can delete database records. Do not remove the `db_data` volume.

## 7. Health and Troubleshooting

### Check service status

```powershell
docker compose ps
```

### View application logs

```powershell
docker compose logs app
```

### View web server logs

```powershell
docker compose logs web
```

### View database logs

```powershell
docker compose logs db
```

### Check the application container's health

```powershell
docker inspect devops-activity-app-1 --format '{{json .State.Health}}'
```

If a service fails, inspect its status and logs before attempting to restart or rebuild it.

## 8. Database Persistence Test

The persistence test checks whether database records survive application container replacement and a complete Compose restart.

### Test A: Recreate the application container

Record the current app container ID:

```powershell
docker compose ps -q app
```

Recreate only the app container:

```powershell
docker compose up -d --force-recreate --no-deps app
docker compose restart web
```

Get the new app container ID:

```powershell
docker compose ps -q app
```

Log in to the application and verify that the previously recorded test request still exists.

### Test B: Restart the Compose environment

Stop the containers without removing the named volume:

```powershell
docker compose down
```

Start them again:

```powershell
docker compose up -d
```

Check the service status:

```powershell
docker compose ps
```

Log in and verify that the same request still exists with its original details.

### Recorded Results

- The app container ID changed from `e92e15a4eb292ee86ec2fbccc92b37ddcf3cbd3011affbc947a5736614641681` to `c0320fad932445fd9f6ea98b164e56485bf7caf0c8499a632b86867d582997a8`.
- The test request remained available after the app container was recreated.
- The test request also remained available after the full Compose restart.
- These observations support that the database records persist independently of the app container and across a Compose restart.

**Warning:** Do not run `docker compose down -v` during this test. Removing the named volume can delete the stored database data. A persistent volume is not a substitute for a database backup.

## 9. Security Inspection

The following commands help inspect the container environment.

### Check the application runtime user

```powershell
docker compose exec app id
```

The tested container returned:

```text
uid=33(www-data) gid=33(www-data) groups=33(www-data)
```

This indicates that the application process uses the `www-data` account rather than the root account for this command.

### Check whether MySQL ports are published

```powershell
docker inspect devops-activity-db-1 --format '{{json .NetworkSettings.Ports}}'
```

The tested result was:

```json
{ "3306/tcp": null, "33060/tcp": null }
```

This indicates that neither database port was published to the host in the inspected container.

### Check the web port

```powershell
docker compose ps
```

The tested web service exposed:

```text
127.0.0.1:8080->80/tcp
```

Binding to `127.0.0.1` restricts this published port to the local host.

### Check Git status and ignored files

```powershell
git status
git check-ignore .env.container
git diff --check
```

Before committing, verify that real environment files, passwords, tokens, database dumps, and other sensitive files are not staged.

## 10. Application Verification

The application should be tested using the fictional student accounts and administrator account prepared for the laboratory.

Verify the following:

- Students can view their own requests.
- A student cannot access another student's protected request.
- The administrator can view requests and update request statuses.
- New requests can be created and saved.
- Request data remains available after the persistence tests.

Record the actual results and capture screenshots for the laboratory report. Do not report a test as passed unless it was performed and verified.

## 11. Git and Submission

Before committing, review all changed and untracked files:

```powershell
git status
git diff --check
```

Stage only the intended laboratory files after checking that no secrets or unrelated changes are included.

```powershell
git add .dockerignore .env.container.example Dockerfile compose.yaml docker/
git add README.md
git status
```

Review the staged changes before committing:

```powershell
git diff --cached
```

If the staged changes are correct, commit and push the laboratory branch:

```powershell
git commit -m "Configure reproducible Laravel container environment"
git push -u origin feature/lab4-containers
```

Create a pull request and request a review from your partner. Record the repository URL, pull request URL, reviewed commit SHA, and merge commit SHA in the laboratory submission.

## 12. Conclusion

Docker Compose provides a consistent way to run the Laravel Request System using separate web, application, and database services. The persistence tests showed that the recorded request remained available after application container replacement and a full Compose restart. The security inspection also confirmed that the app ran as `www-data`, the inspected MySQL ports were not published to the host, and the web service was bound to localhost. These checks provide evidence of the container setup and its tested behavior.

# Lab 8 — Controlled Staging Release

## 1. Overview

This laboratory adds a controlled release path to the Laravel Request System. A release is built once as a versioned Docker image, approved by a reviewer, deployed to a staging service, verified with smoke tests, and rolled back by redeploying the previous version. Development stays as in Lab 4 (Docker Compose with MySQL, `http://127.0.0.1:8080`). Staging runs the same image on Render, with a Supabase (Postgres) database.

The team created its own staging target, deployment workflow and audit script. The instructor confirmed this.

## 2. Environments

| Environment | Where it runs | Database | Used for |
|---|---|---|---|
| Development | Docker Compose on a local computer, `http://127.0.0.1:8080` | MySQL 8.4 (`db_data` volume) | Writing and trying code |
| Test | GitHub Actions jobs | MySQL and Postgres service containers | Automated checks before a release |
| Staging | Render web service DevOps-Staging https://devops-staging-7cut.onrender.com | Supabase Postgres project DevOps Lab Act - Staging | Production-like rehearsal of each release |
| Production | Optional extension: a second Render service and Supabase project | Separate Supabase project | Promotes a version that already passed staging |

The staging image is built from the `render` target of the `Dockerfile`: nginx and PHP-FPM run in one container under supervisord, because Render runs one container per web service. The Compose `web` and `app` targets from Lab 4 are unchanged.

Development uses MySQL and staging uses Postgres. The CI test job therefore runs the test suite on both databases, so differences are caught before a release.

## 3. Release pipeline

The workflow is `.github/workflows/release.yml` (workflow name: **Release**). It is started manually (`workflow_dispatch`) with these inputs:

| Input | Meaning |
|---|---|
| `version` | Version tag such as `v1.4.0` or `v1.4.1-lab-fault` (must start with `v`) |
| `environment` | `staging` or `production` |
| `mode` | `build` (test, build and push from the selected branch) or `redeploy` (reuse the image already pushed for that version; used for rollback and for promotion) |
| `run_migrations` | Run `php artisan migrate --force` against the target database before deploying |

Jobs, in order:

1. **prepare**: validates the version and refuses a production build (production only promotes an existing version).
2. **test**: `composer audit` and `php artisan test` on MySQL and on Postgres.
3. **build**: builds the `render` image for `linux/amd64` and pushes it to GitHub Container Registry. A version that already exists is never overwritten.
4. **resolve** (redeploy mode): finds the digest of an image that was already pushed.
5. **deploy**: waits at the environment's approval gate, optionally runs migrations, calls the Render deploy hook with the exact image digest, then waits until `/health` reports the new version. It writes a release record (version, commit, digest, approver, timestamps) to the run summary and to an artifact.

The deployed artifact is identified by its digest (`ghcr.io/<owner>/<repo>/app@sha256:...`), not by a mutable tag.

### Approval gate

The `staging` GitHub environment requires a reviewer other than the person who started the run. The deploy job stays in the **Waiting** state until the reviewer approves. Environment secrets (the Render deploy hook and optional database credentials) are only released after approval. Before approving, the reviewer checks the CI result, the artifact digest, the target environment and the migration plan.

## 4. How to run a release

1. Merge the changes to `main` (the workflow must exist on the default branch).
2. GitHub, **Actions**, **Release**, **Run workflow**: branch `main`, version `v1.4.0`, environment `staging`, mode `build`.
3. Wait for the tests and the build, then have the reviewer approve the deployment.
4. Check `<staging URL>/health`: it must report the released version and commit.
5. Run the smoke tests below.

Check the version and write a timestamped log row:

```powershell
.\scripts\verify-release.ps1 -Url <staging URL> -ExpectedVersion v1.4.0
```

## 5. Migrations

Render free web services have no shell, so migrations are run in one of two recorded ways:

- the workflow, with `run_migrations` enabled (it prints `migrate:status`, runs `migrate --force`, and prints the status again), or
- from a local computer, with a throwaway container from the exact approved image:

```powershell
.\scripts\artisan-remote.ps1 -Image ghcr.io/<owner>/<repo>/app@sha256:<digest> -EnvFile .env.staging -Command "migrate:status"
.\scripts\artisan-remote.ps1 -Image ghcr.io/<owner>/<repo>/app@sha256:<digest> -EnvFile .env.staging -Command "migrate --force"
```

Do not use `migrate:fresh` or any command that drops tables on staging. Before a release that changes the schema, confirm a recovery point exists (see section 8).

## 6. Staging configuration

Staging settings are Render environment variables. The real values are never committed. `.env.staging.example` lists the names.

| Setting | Requirement |
|---|---|
| `APP_ENV` / `APP_DEBUG` | `staging` / `false` |
| `APP_KEY` | Generated once with `php artisan key:generate --show`, kept the same across releases, different from development and production |
| `APP_URL` | The `https://` Render address |
| `DB_CONNECTION` and `DB_*` | `pgsql`, Supabase session pooler host, a restricted role (`laravel_app.<project-ref>`), `DB_SSLMODE=require` |
| `SESSION_DRIVER`, `LOG_CHANNEL` | `database`, `stderr` (the container filesystem is not persistent) |

The container runs as `www-data` and serves Laravel's `public/` directory through nginx. `php artisan serve` is for local development only. The application trusts the Render proxy (`trustProxies`), and `/health` returns the running version, commit, environment and database status without exposing secrets.

## 7. Smoke tests

Fictional accounts and data only. The test request is labeled `STAGE-LIB-08` (item: HDMI adapter).

| # | Test | Expected |
|---|---|---|
| 1 | Health and revision | `/health` returns status ok and the version matches the release record |
| 2 | Student login | A test student signs in and reaches the request page |
| 3 | Request creation | The student submits the STAGE-LIB-08 request, and it is saved and can be reopened |
| 4 | Administrator status update | A test administrator updates the request status |
| 5 | Student restriction | The student account cannot perform the administrator status change |

**Rollback criteria:** if the request-creation smoke test (test 3, STAGE-LIB-08) fails after a deployment, the previous known-good version is redeployed immediately.

## 8. Faulty release, rollback and recovery

A deliberately faulty version (`v1.0.5-lab-fault`, built from a separate branch that disables the request form without changing the schema) was deployed to staging only, with the instructor's approval. The failing smoke test was recorded, and the known-good version was restored by running the same workflow in `redeploy` mode with the earlier version. The old image was reused by digest; nothing was rebuilt.

**Why the records survive an artifact rollback.** The image contains code only. The data lives in the staging Supabase project, which a deployment never touches. Replacing the running image changes the code, not the tables or rows, so the `STAGE-LIB-08` record keeps the same ID. This holds because the faulty release made no schema change. A destructive schema change would not be undone by redeploying the old image.

**What a database recovery would require** (separate from an artifact rollback):

1. A backup from before the change (a Supabase backup if the plan includes one, otherwise a `pg_dump`).
2. Stop writes so the restore is consistent.
3. Restore the backup into the staging database.
4. Check the schema matches the application version (`migrate:status`) and redeploy a compatible version.
5. Verify the data and re-run the smoke tests.
6. Record the recovery time and any data lost since the backup.

# Lab 9 — Audit and Automate Secure Configuration

## 1. Overview

This laboratory audits the staging configuration with a script, shows that a configuration task is repeatable, and demonstrates detecting and correcting a deliberate configuration drift.

- **Infrastructure as code** describes resources; **configuration as code** controls their settings.
- The **declarative baseline** is `config-audit/baseline.example` (how it should be). The **imperative checks** are `config-audit/audit.sh`, `config-audit/probe.php` and `config-audit/run-audit.ps1` (go and look, then compare).
- A task is **idempotent** if running it again leaves the same end state.
- **Drift** is when the effective setting no longer matches the baseline.

## 2. Baseline

`config-audit/baseline.example` holds nonsecret values only:

| Key | Value |
|---|---|
| `APP_ENV` / `APP_DEBUG` | `staging` / `false` |
| `APP_URL_SCHEME` | `https` |
| `DOCUMENT_ROOT` | `/var/www/html/public` |
| `WRITABLE_PATHS` | `storage bootstrap/cache` (not world-writable) |
| `SERVICE_USER` | `www-data` |
| `DB_CONNECTION` / `DB_SSLMODE` | `pgsql` / `require` |
| `DB_FORBIDDEN_USER_REGEX` | Privileged database accounts that must not be used at runtime (`root`, `postgres`, `supabase_admin`) |
| `MIN_CERT_DAYS` | `7` |

`baseline.production.example` differs only in `APP_ENV`.

## 3. Running the audit

Render free services have no shell, so the audit runs in a throwaway container started from the exact release image (a disposable clone). It reads the environment from a local, git-ignored `.env.staging` and never connects to a database.

```powershell
.\config-audit\run-audit.ps1 -Image ghcr.io/<owner>/<repo>/app@sha256:<digest> -EnvFile .env.staging -Url <staging URL>
```

Each check prints `<check_name> PASS`, `FAIL` or `UNVERIFIED`. The exit code is 1 if any check fails. Secrets are checked for presence only and their values are never printed.

Checks include: effective debug setting, environment label, `https` application URL, `APP_KEY` present, configuration cache current, database driver, TLS to the database, restricted runtime database account, service user, writable paths, document root (application and nginx), no `.env` in the image, and (with `-Url`) the live health check, HTTPS redirect, certificate validity and absence of debug output.

## 4. Controls inspected

| Control | Expected | How observed |
|---|---|---|
| Debug mode | `APP_DEBUG=false`, no stack trace on error pages | `debug_off`, `live_no_debug_output` |
| Document root | Laravel `public/` directory | `document_root`, `nginx_document_root` |
| Writable paths | Writable by the service account, not world-writable | `writable_paths` |
| Least privilege | Runs as `www-data`, not root | `service_user`, `image_user_nonroot` |
| Database access | Restricted role, encrypted connection | `db_runtime_account`, `db_tls` |
| Firewall and services | Only the web service is reachable | Not inspectable from the container (platform_patching_and_firewall UNVERIFIED). The live site answers over HTTPS and redirects HTTP to HTTPS (live_https_redirect PASS).  |
| TLS | Valid certificate, not near expiry | `tls_certificate` devops-staging-7cut.onrender.com, valid, 81 days left, issuer Google Trust Services (CN=WE1) (tls_certificate PASS) |
| Patch responsibilities | Named owner for renewal, firewall and patches | Certificate renewal: Render. Firewall and host patching: Render (web) and Supabase (database). Image, Laravel and Composer dependency patches, and secret rotation: our team, by rebuilding and releasing a new version |
| Secret handling | No secrets in Git or in the image | `env_file_not_in_image`, `app_key_present` |

**Unverified:** the exact grants of the database role (`database_access_scope`) and the platform firewall and patching are not visible from the application container. They are reported as UNVERIFIED with the reason: grants are not queried; needs a SQL session with admin rights (see Supabase SQL editor)

## 5. Repeatable configuration task

Task: set mode `750` on a scratch directory. Both runs happen in one container, so run 2 starts from the result of run 1.

```powershell
docker run --rm --entrypoint sh ghcr.io/<owner>/<repo>/app@sha256:<digest> -c 'mkdir -p /tmp/lab9-permissions-demo; for i in 1 2; do echo "run $i"; stat -c "%a %U %G" /tmp/lab9-permissions-demo; chmod 750 /tmp/lab9-permissions-demo; stat -c "%a %U %G" /tmp/lab9-permissions-demo; done'
```

Expected: after run 2 the mode and ownership equal the result of run 1, which shows the task is idempotent. 

## 6. Drift demonstration

Done only on a disposable clone (a throwaway container with its own environment file). The real staging service is never changed.

```powershell
Copy-Item .env.staging .env.drift          # then set APP_DEBUG=true in .env.drift
.\config-audit\run-audit.ps1 -Image <image@sha256:...> -EnvFile .env.staging -CacheConfig   # baseline passes
.\config-audit\run-audit.ps1 -Image <image@sha256:...> -EnvFile .env.drift   -CacheConfig   # debug_off FAIL
# set APP_DEBUG=false again in .env.drift
.\config-audit\run-audit.ps1 -Image <image@sha256:...> -EnvFile .env.drift   -CacheConfig   # debug_off PASS
```

`-CacheConfig` runs `php artisan config:cache` first, so the audit reads the refreshed effective configuration. 

### `env()` and `config()`

`env()` is called only inside `config/*.php`. Everywhere else the application uses `config('...')`. With a cached configuration, `env()` outside the config files returns `null`, and a changed environment value is ignored until `php artisan config:cache` runs again. The audit checks the effective value (`debug_off`) and whether a stale cache disagrees with the runtime environment (`config_cache_current`).

## 7. Secret handling

- **Provisioned:** generated by the team (`php artisan key:generate --show`, the Supabase role password) and entered into the Render environment, a local git-ignored `.env.staging`, and optional GitHub environment secrets.
- **Restricted:** `.env.*` files are ignored by Git. GitHub environment secrets are released only after the reviewer approves. The application connects with a restricted database role.
- **Rotated:** change the value in Render (and GitHub if used) and redeploy. Rotating `APP_KEY` logs users out and invalidates encrypted data.
- **Revoked:** regenerate the Render deploy hook, delete the GitHub token used for the registry, and reset the database role password.
- **Audited:** the audit reports presence only. GitHub records who approved each deployment, and Render lists every deploy.
- **Access:** Mark Llorca - Reviewer, Seann Wyett - Driver

Nothing secret is committed. Only the audit script, the nonsecret baseline and sanitized documentation are part of this lab's commit.

# Lab 10 — Monitor Laravel and Respond to an Incident

## 1. Overview

This laboratory adds operational monitoring to the Laravel Request System and rehearses an incident response. It adds structured log events, a request identifier, liveness and readiness endpoints, a repeated health checker with an alert rule, an incident runbook, and a simulated database outage in the private local Docker Compose stack. Render and Supabase are not used in this lab; no shared service is changed.

Fictional accounts and records only. Starting revision, Laravel version and local URL (`http://127.0.0.1:8080`): **TODO:** record the commit SHA from `git rev-parse HEAD`.

## 2. Structured logging

Each web request gets a request identifier from the `AssignRequestId` middleware (`app/Http/Middleware/AssignRequestId.php`). The identifier is added to every log line of that request with `Log::shareContext()` and returned in the `X-Request-ID` response header, so related events can be connected.

Two events are written with Laravel's existing logging configuration, only after the operation succeeds:

```php
Log::info('request.created', ['record_id' => $serviceRequest->id, 'outcome' => 'success']);
Log::info('request.status_updated', ['record_id' => $serviceRequest->id, 'new_status' => $serviceRequest->status, 'outcome' => 'success']);
```

Passwords, tokens, request descriptions and personal information are never logged. The timestamp is added by Laravel.

View the log:

```powershell
docker compose exec app tail -n 30 storage/logs/laravel.log
```

(If `LOG_CHANNEL=stderr`, use `docker compose logs --tail 50 app`.)

## 3. Health endpoints

| Route | Purpose | Result |
|---|---|---|
| `/health/live` | Liveness: the web process runs. Does not use the database | Always HTTP 200 |
| `/health/ready` | Readiness: the application can reach the database (`DB::select("SELECT 1")` in `try/catch`) | HTTP 200, or HTTP 503 with a generic `unavailable` status. No exception details or credentials are returned |

Both routes skip the session middleware, so a database outage returns 503 instead of an error page. The local database connection has a 2 second timeout (`PDO::ATTR_TIMEOUT` in `config/database.php`). The Lab 8 `/health` route is unchanged.

## 4. Service level indicator and objective

| Item | Value |
|---|---|
| SLI (availability) | Share of readiness checks that return HTTP 200 within the timeout |
| SLI (latency) | Share of successful checks answered in 500 ms or less |
| SLO | At least 95 % of 20 checks succeed, and at least 95 % of successful checks take 500 ms or less |
| Sampling interval / timeout | 5 seconds / 5 seconds |
| Alert | 2 consecutive readiness failures: one message with time, service name, observed failure and responder. No repeats until a check succeeds (then one `RECOVERED` message) |

See `docs/MONITORING_SLO.md` for the explanations of logs, metrics, traces, availability, error rate, latency and alert fatigue.

## 5. Repeated health checker

Run in Git Bash from the repository root:

```bash
bash monitor/check-readiness.sh http://127.0.0.1:8080/health/ready 20 5
```

It records, for each check, the timestamp, HTTP status, response time and any timeout or connection failure, writes a CSV copy to `monitor/results/` (not committed), and prints the availability SLI, the latency SLI and whether each SLO is met. `bash monitor/check-both.sh` shows liveness and readiness side by side.

## 6. Incident response and outage simulation

The runbook is `docs/INCIDENT_RUNBOOK.md` (detection, triage, communication, containment, evidence preservation, recovery, verification, with an owner for each step). It was written before the fault was introduced.

The outage is created only in the private local stack:

```bash
bash scripts/lab10-db-outage.sh break      # saves .env.container, sets DB_PORT=3399, recreates app, php artisan config:clear
bash monitor/check-both.sh                  # liveness 200, readiness 503
bash monitor/check-readiness.sh http://127.0.0.1:8080/health/ready 8 5   # run the checker twice
bash scripts/lab10-db-outage.sh restore    # original file restored byte for byte, app recreated, config:clear, waits for readiness 200
```

The original project configuration is never edited by hand: the script saves it first and restores it exactly. Actions and timestamps are appended to `monitor/results/incident-actions.log`.

## 7. Post-recovery smoke tests

| # | Test | Expected |
|---|---|---|
| 1 | Student login | A test student signs in |
| 2 | Request creation | The student creates `MON-RECOVERY-10` and reopens it |
| 3 | Administrator status update | A test administrator updates an allowed status |
| 4 | Student restriction | The student cannot perform the administrator-only update |
| 5 | Existing record | The original `MON-LAB-10` record remains available with the same ID |

## 8. Blameless incident review

`docs/INCIDENT_REVIEW.md` records the timeline, impact, verified cause, contributing factors, recovery result and corrective actions with owners. The corrective action is added to the project backlog (**TODO:** GitHub issue link).

## 9. Files added for Lab 10

| File | Purpose |
|---|---|
| `app/Http/Middleware/AssignRequestId.php`, `bootstrap/app.php` | Request identifier |
| Request controller (create and status update) | Structured log events |
| `routes/web.php` | `/health/live` and `/health/ready` |
| `config/database.php` | 2 second database connection timeout |
| `monitor/check-readiness.sh`, `monitor/check-both.sh` | Repeated checker, alert rule, liveness/readiness comparison |
| `scripts/lab10-db-outage.sh` | Reversible local outage simulation |
| `docs/MONITORING_SLO.md`, `docs/INCIDENT_RUNBOOK.md`, `docs/INCIDENT_REVIEW.md` | SLI/SLO, runbook, incident review |


# Lab 11 — Back Up and Restore the Application Database

## 1. Overview

This laboratory creates a consistent backup of the local MySQL database, restores it into a separate database, measures the recovery against an RPO and an RTO, and rehearses the final release. The source database is never overwritten and the source application's connection is never changed. Fictional records only. Starting revision (verified Lab 10): **TODO:** commit SHA. Database engine: MySQL 8.4 in the Docker Compose `db` service.

## 2. Backup, replication and high availability

- **Backup:** a separate copy at a point in time that can be restored later. It protects against bad deletes and bad releases, at the cost of losing changes made after the copy.
- **Replication:** changes are copied continuously to another server. It does not protect against a wrong delete, because the delete is copied too.
- **High availability:** extra servers or failover to reduce downtime. It keeps the data available, including damaged data.

The `db_data` volume is live data, not a backup (see the Lab 4 warning).

## 3. Backup plan and recovery targets

| Item | Plan |
|---|---|
| Scope | The application database (all tables). Uploaded files: none in this application |
| Needed for recovery | The database dump, plus protected configuration: database settings and `APP_KEY` kept in a password manager, never in Git or the dump |
| Method | `mysqldump --single-transaction --quick` (consistent for InnoDB). The live data directory is never copied |
| Schedule / retention | **TODO:** state the proposal (for example daily, 7 daily and 4 weekly copies) |
| Access | Stored outside the repository, owner-only permissions, checksum recorded |
| Restore verification | Restore into a separate empty database; compare row counts and a known record; run the application checks |
| RPO | 24 hours: acceptable data loss, measured in time |
| RTO | 15 minutes: targeted time from the start of the restore to a verified working service |

Details: `docs/BACKUP_PLAN.md`.

## 4. Commands

MySQL is not published to the host, so database commands run through the `db` container. Use Git Bash (PowerShell 5.1 corrupts `>` redirected output).

```bash
export DB_ROOT_PASSWORD='your-local-root-password'   # never write this in a file
export SRC_DB=laravel_request_system

bash scripts/lab11-db.sh counts              # row counts and the BACKUP-LAB-11 record (baseline)
bash scripts/lab11-db.sh backup              # consistent dump outside the repo, size, SHA-256, backup record
bash scripts/lab11-db.sh create-restore-db   # empty database lab11_restore (refuses the source name)
bash scripts/lab11-db.sh restore             # load the dump, prints start and end times
bash scripts/lab11-db.sh compare             # counts and record: MATCH or MISMATCH
bash scripts/lab11-run-restored-app.sh start # separate copy of the app on http://127.0.0.1:8001 using lab11_restore
```

The equivalent handout commands are `mysqldump --single-transaction --quick -u <account> -p <source> > lab11_backup.sql` and `mysql -u <account> -p lab11_restore < lab11_backup.sql`; the scripts run them through `docker compose exec` and add the safety checks. The separate application copy uses the single-container `render` image from Lab 8 with the same environment as the running app (same `APP_KEY`) except `DB_DATABASE`, because the Compose `app` container has no web server of its own.

## 5. Verification of the restored application

| Check | Expected |
|---|---|
| Integrity | Table counts and the `BACKUP-LAB-11` record (ID, owner, status) equal the backup baseline |
| Login and ownership | A test student signs in, opens their own request, and cannot open another student's |
| Administrator access | A test administrator updates an allowed status; a student cannot |
| Readiness | `/health/ready` returns 200 on the restored application, and a new fictional request can be created and reopened |

The recovery timer stops only after these checks pass.

## 6. Recovery measurements

- Recovery interval = restore start to the last required check passing, compared with the 15 minute RTO.
- Data-loss window = simulated incident time minus the backup completion time, compared with the 24 hour RPO. The incident time is simulated and recorded as such.

## 7. Final release rehearsal and readiness checklist

The candidate commit, `php artisan test` (on a separate test database), the build, migration status, dependencies, health and smoke tests on the restored application, and one bottleneck from measured local response times are recorded. The partner records a proceed or fix decision. `docs/OPERATIONAL_READINESS.md` marks each item PASS, FAIL or UNVERIFIED, lists unresolved risks with owners, and has the reviewer verify that the original database was preserved. SQL backups, `.env` files and keys are not committed.

## 8. Files added for Lab 11

| File | Purpose |
|---|---|
| `scripts/lab11-db.sh` | Counts, backup, restore database, restore, compare |
| `scripts/lab11-run-restored-app.sh` | Separate application copy on port 8001 |
| `docs/BACKUP_PLAN.md`, `docs/OPERATIONAL_READINESS.md` | Backup plan, recovery targets, readiness checklist |