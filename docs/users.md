# Users and accounts

Kyanite gets `login`, `su`, `sudo`, `visudo`, `passwd` and the account tools from [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth). Its README is the full reference.

## First run

On an interactive start with no regular user, a first-run assistant asks for a user name and a password. It creates the account in the `sudo` group and leaves `root` locked. Under PRoot it also enables automatic login for that user.

## Managing users

```sh
sudo useradd -m alice
sudo passwd alice
sudo usermod -aG sudo alice
sudo userdel alice
```

Run `sudo visudo` to edit the `sudo` rules. New home folders are filled from `/etc/skel`.

## Boot options

| File | Effect |
| --- | --- |
| `/etc/kyanite/autologin` | Contains a user name; the session starts as that user without a password prompt |
| `/etc/kyanite/no-firstrun` | Turns the first-run assistant off |
| `/etc/kyanite/no-setuid-fix` | Stops init from restoring the setuid bit on the KyaniteAuth programs at each start |

A system running from RAM with no regular user enters as `root` automatically.

## Security

Under PRoot, users and file permissions are **not** a security boundary: nothing enforces them at kernel level.
