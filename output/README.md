# rage

> Fork of [dariogriffo/rage-debian](https://github.com/dariogriffo/rage-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

**Simple, modern and secure file encryption: the Rust implementation of age.**

```sh
rage-keygen -o key.txt                        # post-quantum key pair
rage-keygen -y key.txt                        # print its public key
rage -r age1pq1... -o file.age file           # encrypt to a recipient
rage -R ~/.ssh/id_ed25519.pub -a < f > f.age  # to an SSH key, ASCII armored
rage -p -o file.age file                      # with a passphrase
rage -d -i key.txt file.age > file            # decrypt
rage-mount -t tar backup.tar.age /mnt/backup  # amd64: browse an encrypted archive
```

Files are interchangeable with the Go `age` tool. `rage-keygen` generates
post-quantum hybrid (ML-KEM-768 + X25519) keys by default since 0.13.0
(`--pq=false` for classic X25519). `AGE_PQC_REQUIRED=YES` makes rage refuse
classic recipients.

`rage-mount` (amd64 only, as upstream builds it) mounts an age-encrypted tar
or zip archive read-only through FUSE; unmount with `fusermount3 -u <dir>`.
rage-mount 0.13.0 panics ("All files in tarballs have names") on a tar
with a `./` entry, as `tar -C dir .` makes: name the members instead
(`tar -C dir -cf x.tar a b`). age
plugins (`age-plugin-*`) are found on `$PATH`. Man pages and bash, zsh, fish
and elvish completions are installed.

**[Upstream project](https://github.com/str4d/rage)**
