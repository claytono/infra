# Bootstrapping a Mac

What a person does by hand on a freshly erased Mac before Ansible can manage it,
written for hajnal and any later macOS host. Everything else is Ansible's job:
the Command Line Tools, Homebrew, sudo, users, power and update settings,
Private Wi-Fi Address, Tailscale, node_exporter and the AI services.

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

## 2. Remote Login and the xtal key

- System Settings → General → Sharing → Remote Login: on, for administrators.
- Join the Wi-Fi network. Until Ansible's first run turns off Private Wi-Fi
  Address and the Mac restarts, it may be on a private MAC and a dynamic
  address, so reach it as `hajnal.local`, not `hajnal.oneill.net`. Use IPv4 for
  it: `hajnal.local` also resolves to IPv6 addresses that don't answer, and SSH
  waits on each before trying IPv4.
- From xtal, forget the old installation's host keys, copy the key (this asks to
  trust the new host key, then for coneill's password), and trust the host under
  its other names too:

  ```bash
  for h in hajnal.local hajnal.oneill.net 172.19.74.70; do ssh-keygen -R "$h"; done
  ssh-copy-id -o AddressFamily=inet coneill@hajnal.local
  ssh-keygen -F hajnal.local | grep -v '^#' |
    awk '{ $1 = "hajnal.oneill.net,172.19.74.70"; print }' >> ~/.ssh/known_hosts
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

`-4` makes SSH use IPv4: `hajnal.local` also resolves to IPv6 addresses that
don't answer, and waiting on them outlasts Ansible's 12-second wait for the sudo
prompt.

```bash
ansible-playbook site.yaml -l hajnal -e ansible_host=hajnal.local \
  -e ansible_ssh_extra_args=-4 -e ansible_user=coneill -e setup_upgrade=true \
  --tags setup_upgrade,sudo,users -K
```

## 4. Full run, as ansible

Everything else, with no password needed. Until the restart in step 5 the Mac
may still be on a private MAC and a dynamic address, so this run also uses
`hajnal.local`.

```bash
ansible-playbook site.yaml -l hajnal -e ansible_host=hajnal.local \
  -e ansible_ssh_extra_args=-4
```

## 5. Restart, then a check run

The Private Wi-Fi Address change takes effect after a restart; after it the Mac
uses its hardware MAC and gets its reserved address, 172.19.74.70
(`hajnal.oneill.net`).

```bash
ssh -4 ansible@hajnal.local sudo shutdown -r now
# once it answers on hajnal.oneill.net:
ansible-playbook site.yaml -l hajnal
```

The check run should report `changed=0`.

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
