# Contributing

## General guidelines

- Keep changes focused and avoid unrelated modifications.
- Follow existing patterns and conventions rather than introducing new
  abstractions or dependencies without a good reason.
- Prefer simple, maintainable solutions over unnecessary complexity.
- Do not introduce functionality that is not required by the change.
- Preserve existing behavior unless changing it is part of the intended change.
- Update relevant tests and documentation when behavior changes.
- Never commit secrets, credentials, tokens, or other sensitive information.
- When something is unclear, inspect the existing implementation and Git history
  before making assumptions.

The repository contains multiple languages and technologies, including Puppet,
Ruby, Python, Bash, YAML, and Systemd units. Follow the established conventions
of the relevant language and surrounding code. Do not attempt to enforce a
single coding style across unrelated languages.

## Repository structure

The repository is organized into the following main directories:

- `manifests/`: Main Puppet entry point.
- `site-modules/profile/`: Reusable Puppet profiles and their implementation.
- `site-modules/role/`: Node-specific role composition.
- `data/`: Hiera configuration and node-specific data.
- `spec/`: Puppet RSpec tests.
- `bin/`: Operational scripts and supporting tools.
- `sources/`: systemd units and timers.
- `debian/`: Debian package build configuration.

When extending existing functionality, keep changes within the appropriate
component and maintain the separation between profiles, roles, and configuration
data.

## Testing and validation

The project uses automated checks to validate Puppet manifests, Ruby code, YAML
files, shell scripts, and Puppet RSpec tests. The same checks can be run locally
before submitting changes.

### Validation commands

The repository includes a Containerfile that provides a reproducible validation
environment based on Ruby 3.2 and OpenVox 9.

```console
podman build -t localhost/puppetcode-validation:latest .

podman run --rm \
    -v "$PWD:/workspace:Z" \
    -w /workspace \
    localhost/puppetcode-validation:latest \
    bundle exec rake validate lint check rubocop

podman run --rm \
    -v "$PWD:/workspace:Z" \
    -w /workspace \
    localhost/puppetcode-validation:latest \
    bundle exec r10k puppetfile install --moduledir modules

podman run --rm \
    -v "$PWD:/workspace:Z" \
    -w /workspace \
    localhost/puppetcode-validation:latest \
    bundle exec rake spec
```

Tools such as ShellCheck aren't provided within the container image. These can
be run locally instead:

```console
git ls-files -z '*.sh' | xargs -0 shellcheck -x

yamllint --strict -c .yamllint .

git ls-files -z '*.md' | xargs -0 markdownlint-cli2
```

Run the relevant checks for the files changed. Before considering a complete
change ready, run all applicable validation checks.

## Git commits

Git history is an important part of the project's documentation. Commit messages
should clearly explain the purpose and motivation of a change, making it
possible to understand the history without having to inspect every diff.

### Commit structure

Use the following format for commit titles:

```text
[tag] Imperative summary
```

The tag identifies the component affected by the change. Use lowercase tags
enclosed in square brackets.

Examples of commonly used tags:

- `[base]`: Base system configuration.
- `[apache]`: Apache configuration and reverse proxy.
- `[emby]`: Emby configuration.
- `[grafana]`: Grafana configuration.
- `[mdadm]`: RAID and disk management.
- `[pihole]`: Pi-hole configuration.
- `[podman]`: Container runtime configuration.
- `[prometheus]`: Prometheus, Alertmanager, and Node Exporter.
- `[samba]`: Samba configuration.
- `[tailscale]`: Tailscale configuration.
- `[transmission]`: Transmission configuration.
- `[wittimr]`: WITTIMR configuration.
- `[rockpi-sata]`: Rock Pi SATA firmware and hardware integration.
- `[puppetcode.sh]`: Puppetcode operational scripts.
- `[packaging]`: Debian packaging and releases.
- `[ci]`: CI pipelines and validation.
- `[docs]`: Documentation.
- `[renovate]`: Renovate configuration.

These are examples, not an exhaustive list. Introduce a new tag when necessary,
keeping it consistent with the component or responsibility being changed.

### Commit title

- Keep titles short, preferably no longer than 50 characters.
- Use imperative wording.
- Capitalize the first word after the tag.
- Do not add punctuation at the end.
- Describe the actual change rather than its implementation details when
  those details are not relevant to the reader.

Examples:

```text
[rockpi-sata] Reload config without restart
[puppetcode.sh] Prevent concurrent Puppet operations
[prometheus] Add RAID monitoring alerts
[packaging] Update changelog for v2.10.0
```

### Commit body

A commit body is optional for trivial changes, but strongly recommended
whenever the title alone does not adequately explain the change.

Use the body to explain:

- **Why:** The problem being addressed or the motivation behind the change.
- **What:** The behavior or functionality being introduced, changed, or removed.
- **How:** Relevant implementation details, design decisions, or trade-offs that
  are not immediately obvious from the diff.

Additional guidelines:

- Separate the title and body with a blank line.
- Keep lines to a maximum of 72 characters.
- Use complete sentences and normal punctuation.
- Prefer explaining the reasoning behind a change over simply listing modified
  files or implementation steps.
- Mention relevant limitations or behavioral implications when applicable.
- Avoid repeating information already conveyed by the title.

For example:

```text
[puppetcode.sh] Prevent concurrent Puppet operations

Use flock with a shared lock file to serialize Puppet Code upgrades and
agent applies, ensuring that both operations cannot run simultaneously.

An exclusive lock is required because both operations modify or interact
with the Puppet code environment. Running them concurrently could result
in inconsistent state or interfere with an ongoing upgrade.

The lock is automatically released when the process exits, including
when it terminates unexpectedly.
```

### Atomic commits

Each commit should represent one focused, complete change.

- Do not combine unrelated changes into a single commit.
- Keep refactoring separate from functional changes unless the refactoring is
  inseparable from the implementation.
- A commit must not depend on changes introduced by a later commit.
- When moving or restructuring existing functionality, keep the complete
  operation within a single commit.
- Ensure individual commits leave the repository in a coherent state.

Commit history should tell a logical story of how a feature or change was
implemented.

### Merge commits

Preserve the established branch and merge workflow. Use descriptive branch
names and meaningful merge commit messages.

Examples:

```text
ci/validation-jobs
cleanup/remove-rockpi-sata-rollback
feature/rockpi-sata-config-reload
feature/tailscale-exit-node
```

Do not rewrite published history or squash commits when doing so would
discard useful implementation history.

## Versioning and releases

Puppetcode follows [Semantic Versioning 2.0.0](https://semver.org/). Release
versions use the `MAJOR.MINOR.PATCH` format:

- **MAJOR:** Incompatible changes to existing functionality or interfaces.
- **MINOR:** Backwards-compatible functionality additions.
- **PATCH:** Backwards-compatible bug fixes.

Each release should include an updated `debian/changelog` entry describing the
changes. The release version must be consistent across the changelog and Git
tag.

Creating a Git tag triggers the release pipeline, which builds the Debian
package and publishes it to PackageCloud.
