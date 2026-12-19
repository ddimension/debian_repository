# Signing key

`ddimension-archive-keyring.asc` is the public key that signs the APT
repository (`InRelease`, `Release.gpg`); the site serves the same key as
`ddimension-archive-keyring.gpg` (binary) and `.asc`.

- Fingerprint: `CA57 EAE4 FDF3 D517 3071  097C F6CA 1F4E 8591 714F` (ed25519)
- Valid until 2031-12-18
- Private key: GitHub secret `APT_SIGNING_KEY`, backup in Vaultwarden
  ("debian_repository APT signing key")
