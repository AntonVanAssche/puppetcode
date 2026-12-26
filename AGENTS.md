# Agent instructions

Puppetcode manages the Homer and Marge homelab nodes using Puppet/OpenVox.

Custom classes live under `site-modules/profile` and `site-modules/role`.
Node-specific configuration is stored in `data/nodes`.

Follow existing implementation patterns and conventions. Prefer focused, minimal
changes and avoid introducing unnecessary abstractions or dependencies.

For general contribution guidelines, repository structure, testing commands, Git
conventions, and release procedures, see [CONTRIBUTING.md](CONTRIBUTING.md).

## General development principles

### Understanding the task

- Before making changes, inspect the relevant implementation, tests,
  configuration, and Git history to understand existing behavior and established
  conventions.
- When requirements, existing behavior, or operational implications are unclear,
  ask the user for clarification rather than making potentially disruptive
  assumptions.

### Implementation

- Follow existing patterns and conventions rather than introducing unnecessary
  abstractions, dependencies, or complexity.
- Keep changes focused on the requested task. Do not modify unrelated files,
  reformat unrelated code, or perform opportunistic cleanup outside its scope.
- Preserve existing behavior unless changing it is part of the intended task.
- Update relevant tests and documentation when behavior changes.

### Operational safety

- Do not apply Puppet changes to live nodes, modify production state, or perform
  destructive operational actions unless explicitly requested.
- Never interpret general permission to work on the repository as
  authorization to perform operational changes on live infrastructure.
- Never execute commands on remote servers without first obtaining explicit
  permission from the user. Before requesting permission, explain what you
  intend to run, why it is necessary, and what the expected effects or risks
  are. This applies to both read-only and modifying operations.
- Do not assume that previously granted permission covers subsequent commands
  or unrelated operations. Obtain permission for each distinct remote operation.

### Git workflow

- Never push commits directly to the `master` branch unless explicitly
  instructed to do so. Use a separate working branch for all changes.

### Verification

- After making changes, run the relevant tests and validation checks. Review the
  final diff to ensure that no unintended changes were introduced.

## Puppet manifests

- Use two spaces for indentation.
- Follow established Puppet and Vox Pupuli conventions.
- Document custom classes with Puppet Strings tags such as `@summary`, `@param`,
  and `@example` where appropriate.
- Use typed class parameters and descriptive resource titles.
- Declare class dependencies explicitly using `include`.
- Prefer single-quoted strings unless interpolation or another syntax
  requirement calls for double quotes.

## RSpec tests

- Mirror manifest paths under `spec/classes`.
- Require `spec_helper` and describe the Puppet class.
- Start with `it { is_expected.to compile.with_all_deps }`.
- Assert observable catalog behavior using the existing
  `is_expected.to contain_*` matchers.
- Cover relevant parameter, fact, and Hiera variations.
- Follow existing formatting and matcher conventions.
- Use two-space indentation and include `# frozen_string_literal: true`.
- Reuse existing support and fixtures under `spec/support` and `spec/fixtures`.

## Validation

Before considering a change complete, run the relevant validation checks.

The repository's `Containerfile` provides a reproducible Ruby 3.2 / OpenVox 9
validation environment.

Follow the validation commands documented in [CONTRIBUTING.md](CONTRIBUTING.md).

## Git commits

Follow the Git commit conventions documented in
[CONTRIBUTING.md](CONTRIBUTING.md), including commit title formatting,
imperative wording, atomic commits, and commit body guidelines.

Do not create commits that violate these conventions.
