# pacman-axolot

A pacman repository for [Axolot](https://github.com/Josue2727/Axolot) on Arch Linux and the
distributions built on it (CachyOS, EndeavourOS, Manjaro…), for x86_64. With it, `pacman -Syu`
keeps Axolot up to date like any other package.

## Add it

1. Trust the key that signs the packages:

   ```sh
   curl -fsSLO https://raw.githubusercontent.com/Josue2727/pacman-axolot/main/axolot.asc
   sudo pacman-key --add axolot.asc
   sudo pacman-key --lsign-key 0D6D7C8796192282E39EAF796FCA5EC3FBA1959F
   ```

   The fingerprint is `0D6D 7C87 9619 2282 E39E  AF79 6FCA 5EC3 FBA1 959F`
   (Axolot pacman repository).

2. Add the repository at the end of `/etc/pacman.conf`:

   ```ini
   [axolot]
   Server = https://github.com/Josue2727/pacman-axolot/releases/download/x86_64
   ```

3. Install Axolot:

   ```sh
   sudo pacman -Syu axolot-bin
   ```

From then on, `sudo pacman -Syu` brings each new version.

## Remove it

```sh
sudo pacman -Rns axolot-bin
```

Then delete the `[axolot]` section from `/etc/pacman.conf`, and the key with
`sudo pacman-key --delete 0D6D7C8796192282E39EAF796FCA5EC3FBA1959F`.

## How it works

The packages are the files of the [`x86_64` release](https://github.com/Josue2727/pacman-axolot/releases/tag/x86_64)
of this repository. Every six hours, [`update.yml`](.github/workflows/update.yml) looks for a new
Axolot release. When there is one, it takes the release's own Arch package, checked against the
release's `SHA256SUMS.txt`. Releases that have no Arch package (1.0.0) get one made from the
release's Linux build by Axolot's
[`packages.sh`](https://github.com/Josue2727/Axolot/blob/main/packaging/linux/packages.sh).
[`update.sh`](update.sh) then signs the package and a new database that lists it, and publishes
them. Last, a clean Arch Linux adds the repository as above, installs `axolot-bin`, opens Axolot
and removes it again.

Pre-releases are included while every Axolot release is a beta. The package is named
`axolot-bin`, like the one planned for the AUR, and provides and conflicts with `axolot`.

Problems with Axolot itself go to [its issues](https://github.com/Josue2727/Axolot/issues).
