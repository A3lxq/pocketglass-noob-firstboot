# Pocketglass -- DriftwoodPay (First Boot)

![banner](banner.jpeg)

**Difficulty: Noob tier.** The first box of **Pocketglass**, a new
8-tier mobile application security game -- a separate ladder from
the other Synnefo/Halcyon series games, auditing an Android fintech
app release by release as it ships the same handful of insecure
patterns again and again.

This box: a beta Android banking app ("DriftwoodPay") that hardcodes
its backend API key directly in `strings.xml`, and a second internal
admin token the exact same way. No emulator needed -- download the
APK from the box's own landing page, decompile it with
`apktool`/`jadx`, and use what you find directly against the real
backend the box also hosts. 10 real flags, no decoys.

> "Ship the beta. We'll rotate the key before GA." Nobody ever did.
> See [`STORY.md`](STORY.md) for the full case file.
