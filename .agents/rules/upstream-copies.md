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
Replaces the stock <file> from <dependency> <version>.
```

- `<file>` is the stock file's name, such as `upsd.conf`.
- `<dependency>` and `<version>` name what ships the file, such as the
  `netdata/netdata:v2.12.3` image. When that version is set by something else,
  name that too, so an agent can tell which update changes the file: the Netdata
  parent's image is the default of the Helm chart pinned in
  `kubernetes/netdata/Chart.yaml`, so its marker names the chart and its
  version. Take the copy from the version that is deployed, not from upstream's
  main branch.
- Add `See .agents/rules/upstream-copies.md.` after it, so the next agent finds
  this rule.
- Say where the copy is installed, in place of the stock file, unless that is
  stated right next to it (the Netdata copies have a `path:` key).
- Say where upstream's version is: the repository and the file's path in it at
  that version's tag, such as `src/health/health.d/upsd.conf` in
  netdata/netdata. Versions are compared there, not in the running pod or the
  image, so the comparison works anywhere, including in the Renovate
  evaluation's CI run. If upstream moves the file, update the path along with
  the version.

The rest of the comment says what was changed and why. Copy everything you are
not changing as upstream has it. Alignment and upstream's comments may differ,
and an embedded copy, such as one in a YAML block, is indented further. Compare
without comments, after removing the indentation an embedded copy adds. Then use
`diff -b` where only the amount of whitespace between words may differ, as in
Netdata's health files, and a plain `diff` for YAML and other
indentation-sensitive formats. The result should show only the intended changes.

Find every candidate with:

```bash
git grep -n "Replaces the stock"
```

It also lists files that only mention the marker, such as this rule, other
documentation and rendered output; skip those.

## When the dependency is updated

An update to a dependency with a marked copy, from Renovate or by hand, also
checks each copy. An update to what pins the version, such as a Helm chart that
deploys a new image, counts when it changes that version; the rendered `helm/`
diff shows whether it does.

1. Diff upstream's version of the file between the tag of the version in the
   marker and the tag of the version being deployed: fetch the file at each tag
   from the repository the marker names, or diff a clone between the two tags.
2. Carry every upstream change into the copy, unless it conflicts with what the
   copy changed on purpose; report any such conflict instead of choosing.
3. Change the marker's version to the version being deployed, in the same PR as
   the update.

If the stock file is unchanged, still update the marker's version, so it always
names the version the copy was last compared with.
