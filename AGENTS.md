# Homelab Infrastructure Repository

## Overview

This is a homelab infrastructure monorepo managed with automation,
repeatability, and infrastructure as code principles.

**Detailed documentation is organized in [.agents/rules/](.agents/rules/)**
including:

- **[overview.md](.agents/rules/overview.md)** - Development environment (Nix)
- **[workflow.md](.agents/rules/workflow.md)** - Development workflow principles
- **[ipv6.md](.agents/rules/ipv6.md)** - IPv6 addressing; points to
  [docs/ipv6.md](docs/ipv6.md)
- **[backups.md](.agents/rules/backups.md)** - Restic backup architecture for
  hosts and Kubernetes storage
- **[upstream-copies.md](.agents/rules/upstream-copies.md)** - Marking
  configuration that replaces a dependency's stock file, and checking it when
  the dependency is updated
- **[kubernetes/](.agents/rules/kubernetes/)** - Kubernetes deployment patterns
  (GitOps, Helm rendering, External Secrets, resource requests and limits,
  LoadBalancer addresses, LAN attachments)
- **[ansible/](.agents/rules/ansible/)** - Ansible usage guidelines
- **[opentofu/](.agents/rules/opentofu/)** - OpenTofu/Terraform usage
- **[tooling/](.agents/rules/tooling/)** - Pre-commit hooks, CI/CD, and
  Authentik integration
- **[tooling/github-repos.md](.agents/rules/tooling/github-repos.md)** -
  Checklist for creating a GitHub repo, making one public, or adding, renaming
  or removing a pull-request workflow
- **[integrations/](.agents/rules/integrations/)** - Home Assistant and other
  integrations
- **[integrations/synology.md](.agents/rules/integrations/synology.md)** -
  Synology troubleshooting resources

## Architecture Principles

- **GitOps for Kubernetes**: We test locally first with `kubectl apply -k`
  before creating PRs for ArgoCD deployment
- **Kubernetes service access**: Use configured ingress by default. Use
  `kubectl port-forward` only when direct service access is explicitly required
- **Infrastructure as code**: All changes tracked in version control
- **Automation first**: Prefer scripts and tooling over manual steps
