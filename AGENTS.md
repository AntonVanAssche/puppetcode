# Contributing guidance

Puppetcode manages the Homer and Marge homelab nodes with Puppet/OpenVox.
Custom classes live under `site-modules/profile` and `site-modules/role`;
node data is in `data/nodes`. Follow nearby code and tests when extending
existing functionality.

## RSpec tests

- Add class tests under `spec/classes`, mirroring the manifest path. For
  example, test `profile::base::packages` in
  `spec/classes/profile/base/packages_spec.rb`.
- Require `spec_helper` and describe the Puppet class being tested.
- Start with a compilation assertion:
  `it { is_expected.to compile.with_all_deps }`.
- Assert the resulting resources, parameters, and relationships using the
  existing `is_expected.to contain_*` style. Cover relevant parameter, fact,
  or Hiera variations when behavior depends on them.
- Keep examples focused on observable catalog behavior and follow the
  surrounding file's formatting and matcher style. Ruby specs use two-space
  indentation and the repository's RuboCop configuration; include
  `# frozen_string_literal: true` as in existing specs.
- Test support and fixture configuration are in `spec/support` and
  `spec/fixtures`; use these rather than introducing parallel test setup.

## Puppet manifest style

- Use two spaces for indentation and follow the established Puppet and
  Vox Pupuli conventions in adjacent manifests.
- Document custom classes with Puppet Strings tags such as `@summary`,
  `@param`, and a short `@example` where useful.
- Use typed class parameters, descriptive resource titles, and explicit
  `include` declarations for class dependencies. Keep resource attributes
  aligned as in existing manifests.
- Prefer single-quoted strings unless interpolation or another syntax
  requirement calls for double quotes. Keep changes consistent with nearby
  code.

## Validation

The GitHub Actions workflow runs the following checks:

```sh
bundle exec rake validate lint check rubocop
yamllint --strict -c .yamllint .
git ls-files -z '*.sh' | xargs -0 shellcheck -x
bundle exec r10k puppetfile install --moduledir modules
bundle exec rake spec
```

Install Ruby dependencies with Bundler first. Install Puppet modules with
r10k before running RSpec. The repo's `Containerfile` provides the Ruby 3.2 /
OpenVox 9 validation environment; from the repository root, build and run the
same Puppet checks and specs with:

```sh
podman build -t localhost/puppetcode-validation:latest .
podman run --rm -v "$PWD:/workspace:Z" -w /workspace \
  localhost/puppetcode-validation:latest \
  bundle exec rake validate lint check rubocop
podman run --rm -v "$PWD:/workspace:Z" -w /workspace \
  localhost/puppetcode-validation:latest \
  bundle exec r10k puppetfile install --moduledir modules
podman run --rm -v "$PWD:/workspace:Z" -w /workspace \
  localhost/puppetcode-validation:latest \
  bundle exec rake spec
```

Run the relevant checks for the files changed; before submitting a complete
change, run all applicable CI checks, including YAML lint and ShellCheck.

## Git commits

- Make each commit atomic: one focused, complete change, with no unrelated
  cleanup.
- Use the repository's `[area] Imperative summary` convention, with a
  lowercase area tag such as `[profile]`, `[spec]`, `[ci]`, or `[docs]`.
- Keep the title short (50 characters or fewer), capitalize the first word
  after the tag, use imperative wording, and omit ending punctuation.
- For changes that need explanation, add a body after a blank line. Explain
  why and what the change accomplishes, and how when that is not obvious.
  Keep body lines to 72 characters or fewer and use normal punctuation.
