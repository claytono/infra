# Copies of Upstream Files

Some configuration replaces a dependency's stock file instead of adding to it,
such as the Netdata parent's `health.d/cpu.conf` and `health.d/upsd.conf` in
`kubernetes/netdata/values.yaml`. A replaced file no longer follows upstream: an
alert Netdata later adds or fixes in its own copy never reaches ours. Each copy
is therefore marked, so it can be found and compared when the dependency
changes.

## Marking a copy

When you replace a stock file, put a comment directly above the copy, starting
with this sentence:

```text
Replaces the stock <path> from <dependency> <version>.
```

- `<path>` is the file's path as upstream names it, such as
  `health.d/upsd.conf`.
- `<dependency>` and `<version>` are what the copy was taken from, such as
  `Netdata v2.12.3`. Take the copy from the version that is deployed, not from
  upstream's main branch.
- Add `See .agents/rules/upstream-copies.md.` after it, so the next agent finds
  this rule.

The rest of the comment says what was changed and why. Copy everything you are
not changing exactly as upstream has it, so a diff against upstream shows only
the intended changes.

Find every copy with:

```bash
git grep -n "Replaces the stock"
```

## When the dependency is updated

An update to a dependency with a marked copy, from Renovate or by hand, also
checks each copy:

1. Diff the stock file between the version in the marker and the version being
   deployed.
2. Carry every upstream change into the copy, unless it conflicts with what the
   copy changed on purpose; report any such conflict instead of choosing.
3. Change the marker's version to the version being deployed, in the same PR as
   the update.

If the stock file is unchanged, still update the marker's version, so it always
names the version the copy was last compared with.
