# Bootstrapping a Mac

What a person does by hand on a freshly erased Mac before Ansible can manage it,
written for hajnal and any later macOS host. Everything else is Ansible's job:
the Command Line Tools, Homebrew, sudo, users, power and update settings,
Tailscale, node_exporter and the AI services.

The commands use hajnal; for another Mac, substitute its name and address.

Run the Ansible commands on xtal from the repo's `ansible/` folder.

## 1. Setup Assistant

- Create the admin account `coneill`.
- Skip signing in with an Apple Account if you can.
- Leave FileVault **off**. With it on, a restart leaves the Data volume locked
  until someone logs in with a password, so SSH keys and the services don't work
  after an unattended restart. Ansible checks this and stops with instructions
  if it's on. To check or fix it by hand:

  ```bash
  fdesetup status          # should say "FileVault is Off."
  sudo fdesetup disable    # asks for coneill's password
  ```

## 2. Sharing, network and the xtal key

- System Settings → General → Sharing → Remote Login: on, for administrators.
- System Settings → General → Sharing → Screen Sharing: on, with access for only
  coneill. Only this switch gives Screen Sharing permission to capture the
  screen and send input; Ansible checks that it is on.
- System Settings → Privacy & Security → Allow accessories to connect: Always.
  Otherwise a USB Ethernet adapter or KVM stays unused until someone at the Mac
  approves it.
- Join the Wi-Fi network. It stays on as a backup, on a dynamic address.
- Plug in the USB Ethernet adapter. hajnal's DHCP reservation, 172.19.74.70
  (`hajnal.oneill.net`), is on the adapter's MAC in `opentofu/locals.tf`; for a
  different adapter or Mac, change the MAC there and apply it first.
- From xtal, forget the old installation's host key and copy the key (this asks
  to trust the new host key, then for coneill's password):

  ```bash
  ssh-keygen -R hajnal.oneill.net
  ssh-copy-id coneill@hajnal.oneill.net
  ```

## The Mac in the inventory

The commands below need the Mac in `inventory/default/10-hosts`: in the host
list and in the `[macos]` group, which keeps it out of the computed `linux`
group. For a new Mac, add it there first:

```ini
hajnal ansible_host=hajnal.oneill.net domain=oneill.net
...
[macos]
hajnal
```

## 3. Bootstrap run, as coneill

This run does only what the full runs need: `coneill` has no passwordless sudo
yet, so it asks for its password (`-K`). The tags limit it to the Command Line
Tools, which provide Python (`setup_upgrade`, with `setup_upgrade=true`),
passwordless sudo for the `admin` group (`sudo`) and the `ansible` user with the
xtal and Semaphore keys (`users`). It takes a few minutes.

```bash
ansible-playbook site.yaml -l hajnal -e ansible_user=coneill \
  -e setup_upgrade=true --tags setup_upgrade,sudo,users -K
```

## 4. Full run, as ansible

Everything else, with no password needed.

```bash
ansible-playbook site.yaml -l hajnal
```

## 5. Check run

Run the same command again; it should report `changed=0`.

## 6. Tailscale name and key expiry

The full run joined the tailnet as one of your own devices. A reinstalled Mac is
a new device, so while the old one is still listed it joins as `hajnal-1`. In
the Tailscale admin console, under Machines:

1. Remove the old, offline hajnal, if there is one.
2. Rename `hajnal-1` to `hajnal` (Edit machine name).
3. Disable key expiry on it, as for every other host.

The cluster's egress proxy reaches hajnal as `hajnal.cow-banjo.ts.net` and keeps
forwarding to the old device's address until it restarts. After a rename,
restart it and check that the AI service probes pass:

```bash
kubectl delete pod -n tailscale -l tailscale.com/parent-resource=hajnal-ai
```

## Installing macOS updates by hand

macOS installs updates itself when it can, but on Apple silicon an OS update
needs a volume owner's password, which a Mac with nobody logged in may never
get. `MacOSUpdatesPending` fires after 10 days. Install over SSH; the password
is typed without echo and never stored, and with nobody logged in `-R` restarts
the Mac on its own:

```bash
read -rs pw && printf '%s\n' "$pw" | sudo softwareupdate -i -a -R --user coneill --stdinpass; unset pw
```
