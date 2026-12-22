# AUR package: sekai-lyrics

Release steps:

1. Make the GitHub repo public.
2. Tag the release: `git tag v0.1.0 && git push origin v0.1.0`
3. Download the tag tarball, compute its sha256, and replace `SKIP`
   in PKGBUILD with the real checksum.
4. Regenerate .SRCINFO: `makepkg --printsrcinfo > .SRCINFO`
5. Create an AUR account and add your SSH public key.
6. Clone the AUR repo and push PKGBUILD + .SRCINFO:
   `git clone ssh://aur@aur.archlinux.org/sekai-lyrics.git`

Users then install with `yay -S sekai-lyrics` and run `sekai-lyrics`.
