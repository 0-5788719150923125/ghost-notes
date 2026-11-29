# Shipping

**Status.** Built: CI that runs the gates, exports Linux, Windows, macOS and Android, launches the Windows and macOS
builds and publishes a release per green commit (`.github/workflows/build.yml`, `scripts/build.sh`,
`scripts/package_release.py`), the in-app updater (`AppUpdate`), and exports that run from their own folder. Decided, not
begun: nothing from upstream until it is a week old, every helper in a sandbox, renders cut into spans in the cloud, and a
Steam release. No person has run Ghost Notes on Windows or a Mac.

## Next

### Builds
- Run it on a real Windows machine and a real Mac: CI's launch checks are headless, so the picture (Forward+ on Metal,
  MoltenVK on an Intel Mac), the Python hosts and the fetched programs are untried there.
- Android: a release key (the APK is signed with the debug key until the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables are
  set), a `version/code` that rises, and a way to hand the APK out.
- Gatekeeping is bounded by its longest gates (`scripts/check.sh --list --jobs 4`): a much shorter run means making those
  cheaper.
- Native Windows editor setup in `scripts/setup_godot.py`, which installs the templates on Linux only.
- Godot's optimized templates print `focus_entered` / `tree_exited` disconnect errors (godotengine/godot#89657): check
  again once an official build carries the fix, before reading them as the project's.

### Before a Steam release
- Linux FFmpeg from a GPL build (BtbN's): Martin Riedl's Linux build is configured `--enable-nonfree`, which FFmpeg's
  license calls unredistributable (the `ffmpeg` row in `src/platform/deps.gd`).
- A THIRD_PARTY_NOTICES.txt beside the binary and an About panel, which docs.py could make from `Deps` and the license
  files: Godot's bundled libraries, the OFL fonts in `fonts/`, CMUdict, LibriTTS (Google LLC) and LibriTTS-P.
- A "remove downloaded components" action in the Setup panel: Steam runs no uninstall scripts on Linux.
- The store page and Content Survey: Live-Generated AI (the voices, the table's text and images, illustrations) and its
  guardrails, "Requires 3rd-Party Account", and the first-run downloads with their sizes.
- An EULA giving users commercial rights to their exports.
- The license comments made true: `hosts/voice/requirements.txt`'s header says phonemizer and espeakng-loader are not
  installed while its lines install them, and `src/platform/deps.gd` says no GPL Piper code is installed.

### Nothing from upstream until a week old
- One constant in `Provision`, SETTLE_DAYS (7). Every `uv pip install` takes `--exclude-newer "<SETTLE_DAYS> days"`; floors
  stay floors, and a floor never names a release younger than the delay.
- Fetched programs: `Provisioner._release` takes the newest release at least that old (GitHub's `/releases`, never
  `/releases/latest`; PyPI's upload times for uv; Mathlib's releases in `Provision.pick_mathlib`). Riedl's FFmpeg is a
  "latest" redirect: find out whether older builds are listed with dates, else wait on its `Last-Modified`.
- The delay goes into `Provision.env_digest`, so each environment is rebuilt once: an upgrade keeps an installed version
  newer than the cutoff. The dev machine takes the delay too. Data fetched at run time is not delayed.

### A sandbox for every helper
- Linux: a row per helper (a sandbox field on the `Deps` rows) saying its network, graphics card, reads and writes,
  joined by the paths a caller hands it; started through `Subprocess`, so every run is covered; the home folder and
  ghost's secrets in user:// (`youtube/`, the agent tools' token, other notes) kept out. Only URL import, page capture and
  the Mathlib build need the network; only training needs the graphics card.
- bwrap first (`hosts/compute/run.py`'s `sandbox_argv` made general); Landlock where bwrap fails (stock Ubuntu 24.04's
  AppArmor): a launcher run as `python -I -S` restricts itself before `site.py` reads any `.pth`, or restricts and then
  `execv`s a program that is not Python. The install's import check runs inside it.
- The switch: `[deps]` sandbox, on by default, a Setup panel checkbox naming this machine's sandbox or how to get one. A
  self-test at an interactive launch, on a worker; if it fails and the user was never asked, one dialog (keep it on, the
  default, or run without) and never again. A read-only process never prompts; on but broken, a helper does not start
  and says why.
- macOS: the same rows as a Seatbelt profile (`sandbox-exec -p`). Windows: a restricted token, a job object and folders
  opened by ACL; until then its self-test fails and it asks once.
- The voice host stops fetching for itself: Piper's voices and nltk's data move to the Provisioner, kaikki.org lookups go
  through the app, and it runs with no network.
- A gate: a sandboxed helper fails to read a planted file outside its folders, to write outside them and to connect out;
  the control, the sandbox off, succeeds. A fake home, the setting never written. Whether bwrap runs on CI's
  `ubuntu-24.04` runner.

### Rendering in the cloud
- Measure a frame first: a short render of a long table export with the Exporter's own argv and `--until 20`, with
  `top -H` and `nvidia-smi` beside it, and `strace -f -e trace=openat` for every file it reads.
- One spot GPU instance by hand (a g7.2xlarge, a g6.4xlarge if G7 is thin) with the official Godot build: its speed,
  whether Vulkan under Xvfb works on AWS's driver, and a cold shader cache's cost.
- A span: `--from` and `Stitch` already render a stretch again on this machine. A span also needs a warm-up (rendered from
  T - P, frames kept from T) and a gate that renders a short show whole and as two spans and compares the seam's frames
  exactly (control: no warm-up on a show with subtitles). Exact frames hold on one GPU and one Godot binary, so a job's
  spans run on one instance type.
- Physics to a span's start: each worker bakes to T - P (`TablePhysics`); checkpoints in a file only if that eats the gain.
- N spans as N processes on this PC, stitched, so the cloud changes only where spans run.
- `../platformer` holds what lives between renders, in a workspace of its own: a golden image (Ubuntu 24.04, the NVIDIA
  driver with Vulkan, Xvfb, ffmpeg, the official Godot), a bucket whose jobs expire in 7 days, a public subnet with
  nothing inbound and an S3 gateway endpoint (no NAT), a launch template and no instances at rest, one narrow principal,
  a budget alert, and a spot quota raised before the first job.
- Ghost's launcher: the bundle to S3, an instant spot fleet with one span a worker (presigned links in its user data, a
  shutdown timer set at boot), a span started again when spot takes its machine, the seams checked, stitched and
  uploaded from the PC. The aws CLI is a `Deps` row; the credentials are the user's own named profile.

## Decided
- No pins or lockfiles: the bleeding edge, failing fast - a week behind it.
- Every helper runs in a sandbox, on by default and off only by the user's hand. Outside it: the AI agents (`claude`,
  `codex`, `grok`, with their own sandboxes), ghost itself, the machine's own tools (`xvfb-run`, `setpriv`), and maybe
  Chromium (try Landlock). An agent's computed code keeps its own sandbox whatever the switch says.
- Not Docker: it does not stop a bad release, and it needs root, WSL2 or a VM with no graphics card. No release signing
  at this scale, and `AppUpdate` takes no delay: CI is trusted.
- macOS stays signed ad hoc, not notarized, and iOS waits, until there is a paid Apple developer account.
- Renders go wide, not up: spans on many spot instances cost about what one machine does, and a bigger machine buys
  little. AWS Batch is the fallback if a plain fleet turns fiddly. The upload's tokens never leave the PC.
- On Steam the AI runs on each user's own installed, logged-in CLIs; ghost never touches a credential. Everything runs
  locally and nothing reaches the developer (face geometry is biometric data).
- A Piper voice is added only after reading its card and its whole fine-tuning chain: no research-only or
  non-commercial voice.

## Open
- Steam: does bring-your-own-account pass review (ask Steamworks support)? The YouTube import in a Steam build: left out
  (recommended), yt-dlp kept with YouTube blocked, or kept on a lawyer's opinion.
- OpenAI: Codex on a ChatGPT login inside a distributed app (its interest form, or users told to log in with an API key).
  xAI: Grok Build's terms for an app that spawns it, not read yet.
- Price: free, a supporter pack, or paid. It matters only to payments in the app (Steam Wallet) and to which AI logins
  fit; premium AI features are the worst fit.
- H.264 and AAC patents, low and shrinking: Via LA's free tier, the OS encoders, or AV1 and Opus.
- The Steam Linux Runtime: can a Steam-launched ghost see the host's `xvfb-run`, `setpriv` and `fallocate`? Signing and
  notarizing a Steam macOS build is not researched.
- The store name (a trademark search first), and whether a shipped build gets its own user:// folder, moved over once.
- One release a day, if wanted: the day's first green commit or its last.
- The cloud: where the choice lives (a Setup row, "Render on: this PC / AWS", is the guess), the region, a monthly
  spend cap, and whether Likeness renders, with their large actor folders, come now or later.
