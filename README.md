# ssh-config-composer

Compose one OpenSSH client config from a directory of ordered host fragments. Fragments are merged by filename, and `Include` lines are expanded in place so the final file has a deterministic order.

## Quick start

```sh
git clone https://github.com/v16Pm8JUh/ssh-config-composer.git
cd ssh-config-composer
bin/ssh-config-build --fragments examples/fragments --output ssh_config
```

Preview without writing:

```sh
bin/ssh-config-build --fragments examples/fragments
```

## Options

| Flag | Default | Purpose |
| --- | --- | --- |
| `--fragments DIR` | `.` | Directory scanned for `*.conf` fragments |
| `--output FILE` | stdout | Write the merged config to `FILE` |
| `--list` | off | Print fragment paths in merge order |
| `--strict` | off | Reject duplicate `Host` patterns |
| `-h`, `--help` | | Show usage |

## Merge rules

1. Top-level fragments are read in filename order.
2. `Include` directives are expanded at their location.
3. Relative include paths are resolved from the including fragment.
4. Include cycles and missing targets are errors.
5. Strict mode rejects repeated `Host` patterns across the merged output.

## Example

Input fragments:

```text
examples/fragments/10-base.conf
examples/fragments/20-work.conf
```

Output excerpt:

```text
Host *
    AddKeysToAgent yes
    IdentitiesOnly yes

Host work-*
    User deploy
    HostName git.internal
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Config rendered successfully |
| `2` | Invalid arguments, missing fragment, include error, or strict duplicate |

## Tests

```sh
tests/run-tests.sh
```

The suite creates temporary fragments and checks merge order, include expansion, strict duplicate detection, and missing include errors.
