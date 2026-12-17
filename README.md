# Patched sing-box build with ML-DSA and SecP384r1MLKEM1024

An unofficial, patched build of [sing-box](https://github.com/SagerNet/sing-box)
for a home router (linux/arm64). It is not associated with or endorsed by
sing-box or SagerNet; report problems with this build here, not upstream.

What differs from upstream's release:

- **Go 1.27**, for ML-DSA certificates in TLS 1.3. Upstream's 1.15.0-beta.1
  release uses Go 1.26, which has none.
- **`patches/secp384r1mlkem1024.patch`**: lets `curve_preferences` name
  `SecP384r1MLKEM1024` (TLS group 4589). Go supports it; sing-box's option
  parser stops at `X25519MLKEM768` (1.15.0-beta.1).
- **The image** is `scratch` with the binary, the CA bundle and time zone data
  taken from upstream's pinned image: no shell, no package manager.

`build.conf` pins the upstream commit, the Go release (with the tarball's
SHA-256) and the SHA-256 of both binaries. The version is upstream's plus
`-pq1`, as `sing-box version` shows and as the image tag (`v1.15.0-beta.1-pq1`) says.

## Using it

Pin the image by digest; the workflow's summary shows the reference:

```
ghcr.io/<owner>/<repository>:v1.15.0-beta.1-pq1@sha256:<digest>
```

Check where it came from with the GitHub CLI:

```sh
gh attestation verify oci://ghcr.io/<owner>/<repository>:v1.15.0-beta.1-pq1 --repo <owner>/<repository>
```

The build is reproducible: building `build.conf`'s commit with the same Go
release gives the same binaries, and `build.sh` refuses any other result.
To check a published image by hand, copy `/usr/local/bin/sing-box` out of it
(`podman create`, `podman cp`) and compare its SHA-256 with `sha256_arm64`.

The workflow also keeps both binaries as a run artifact (90 days); the amd64
one is for checking configurations on another machine with the same build.

## Building

Locally, with the pinned Go release first on `PATH` (`GOTOOLCHAIN=local`) and,
for the image, podman:

```sh
PATH=/path/to/go1.27.4/bin:$PATH ./build.sh --image ghcr.io/<owner>/<repository>
```

The binaries land in `out/<version>/`. On GitHub, `.github/workflows/build.yml`
runs the same script on every push to `main` (and by hand), pushes the image
to `ghcr.io/<owner>/<repository>` with the job's own token and attests the
image and the binaries. Its actions are pinned by commit.

## Updating

1. Pick the upstream release; check whether a newer one supports
   SecP384r1MLKEM1024 and ships with Go >= 1.27 (then this build can go).
2. Set `version` and `commit` (the tag's commit) in `build.conf`, update the
   patch if it no longer applies, and the `FROM` digest in the Dockerfile
   (the arm64 manifest of the matching upstream tag). A new Go release:
   `go_version` and `go_sha256` from <https://go.dev/dl/?mode=json>.
3. Build once with the binary hashes set to anything, put the printed hashes
   in `build.conf`, and build again from scratch: they must match.
4. Push to `main`; the workflow publishes the image.

## License

GPL-3.0-or-later, as sing-box (`LICENSE`). The image contains sing-box
built from the upstream commit in `build.conf` with the patches in
`patches/`, which together are its corresponding source.
