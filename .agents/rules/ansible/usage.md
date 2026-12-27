---
paths: ["ansible/**/*"]
---

# Ansible Usage

## Working Directory

**Always run ansible commands from the `ansible/` directory at the root of this
repository**

This ensures `ansible.cfg` is used for proper `roles_path` and other settings.

## Deploying Changes

Run `site.yaml` with a host limit to deploy changes:

```bash
cd ansible && ansible-playbook site.yaml -l <hostname>
```

Always limit to specific hosts when testing changes.

## File Extensions

**Use `.yaml` extension for YAML files**, not `.yml`

## Role and Collection Sources

Prefer git-based sources over Ansible Galaxy in `requirements.yml`: pin each
role and collection to its GitHub repository and tag (`src:` for a role, the
repository URL in `name:` with `type: git` for a collection) rather than a
Galaxy name. `galaxy.ansible.com` is a single point of failure — when it is
down, every `ansible-galaxy install` and the CI check fail. This is a
preference, not a prohibition; something not on GitHub may stay on Galaxy.
