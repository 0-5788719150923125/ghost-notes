extends RefCounted
class_name Deps

## Deps - every external program and environment ghost uses, in one place. Resolution and reporting are the
## same code: [method resolve] is what launches things ([Subprocess] runs every child through it, so a bare
## "ffmpeg" becomes an absolute path), and [method report] is what the Setup panel lists, asking the same
## resolver so the panel cannot claim a dependency is present while the launch path fails to find it.
##
## Three kinds of row. [constant FETCHED] are programs ghost downloads and keeps current (FFmpeg, uv);
## [constant MANAGED] is what ghost builds with them: its own Python and one environment per feature. Both are
## installed by the `Provisioner` autoload (see [Provision]). [constant TOOLS] are the programs that stay the
## machine's own: Linux system utilities and the AI CLIs, which keep their own logins.
##
## The path problem, for programs found on the machine: a GUI-launched app does not inherit a shell's PATH (on
## macOS a double-clicked app gets `/usr/bin:/bin:/usr/sbin:/sbin`; on Linux `~/.local/bin` and Flatpak/snap
## exports are missing). [method search_dirs] scans PATH plus each platform's usual install places as a
## filesystem lookup, not a `which` subprocess: microseconds, identical on all platforms.
##
## Windows: every candidate is tried against `PATHEXT` (a `.cmd` shim is how npm tools appear), and a virtualenv
## keeps its programs in `Scripts\`, not `bin/` ([method venv_bin]).
##
## Adding a dependency is one row in one of the three tables; the Setup panel, the `--deps` report, the
## feedback record's environment block and the hints are all rendered off them.

## Severity: the consequence of the program being absent.
enum { TIER_FEATURE, TIER_EXTRA }

## Where a row's state comes from: the machine, a program ghost builds from what it fetched, or a program ghost
## downloads itself.
enum { KIND_TOOL, KIND_MANAGED, KIND_FETCHED }

## Programs ghost downloads from their upstream releases, checks against the published SHA-256 and
## keeps current. `provides` are the program names it answers [method resolve] for; `sources` says
## where each machine's build comes from (`*` is every machine), in a form [Provision] reads. A row
## with `tree` is a whole distribution, unpacked as it ships (a TeX, a Lean toolchain), its
## programs found by name in a `bin` folder inside it; any other row is a few programs lifted out.
## A `bundled` row's program is carried by every desktop build too ([method Provision.bundled]).
## Only `uv`, FFmpeg, Git and Python are fetched at launch ([constant Provisioner.BOOT]); the rest the
## first time a feature asks.
const FETCHED := [
	{
		"key": "ffmpeg",
		"name": "FFmpeg",
		"kind": KIND_FETCHED,
		"provides": ["ffmpeg", "ffprobe"],
		"version_args": ["-version"],
		"tier": TIER_FEATURE,
		"size": "~70 MB (~115 MB on Windows)",
		"used_for": "Masking (clip prep, waveforms, thumbnails), video export and transcode, film "
			+ "panels, and decoding the audio formats the engine has no loader for (FLAC, and MP3 "
			+ "in some builds). Ghost Notes downloads the newest release itself: Martin Riedl's static "
			+ "builds on Linux and macOS, Gyan Doshi's on Windows, BtbN's on Windows on ARM.",
		"sources": {
			"linux-x86_64": {"via": "riedl", "os": "linux", "arch": "amd64"},
			"linux-arm64": {"via": "riedl", "os": "linux", "arch": "arm64"},
			"macos-arm64": {"via": "riedl", "os": "macos", "arch": "arm64"},
			"macos-x86_64": {"via": "riedl", "os": "macos", "arch": "amd64"},
			"windows-x86_64": {"via": "github", "repo": "GyanD/codexffmpeg",
				"asset": "^ffmpeg-[0-9.]+-essentials_build\\.zip$"},
			"windows-arm64": {"via": "github", "repo": "BtbN/FFmpeg-Builds",
				"asset": "^ffmpeg-n([0-9.]+)-latest-winarm64-gpl-[0-9.]+\\.zip$"},
		},
		"site": "https://ffmpeg.org/download.html",
	},
	{
		"key": "uv",
		"name": "uv",
		"kind": KIND_FETCHED,
		"provides": ["uv"],
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"size": "~20 MB",
		"used_for": "Builds Ghost Notes' Python environments: installs Python itself, then each "
			+ "feature's packages, from its own cache. The newest release, from PyPI.",
		"sources": {"*": {"via": "pypi", "package": "uv"}},
		"site": "https://docs.astral.sh/uv/",
	},
	{
		"key": "git",
		"name": "Git",
		"kind": KIND_FETCHED,
		"provides": ["git"],
		"tree": true,
		"bundled": true,
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"size": "~45 MB (~65 MB on a Mac)",
		"used_for": "Keeps the history: every save of your notes, scripts and things, in a repository of "
			+ "Ghost Notes' own, and its backup. GitHub Desktop's standalone build, its newest release; every "
			+ "desktop build of Ghost Notes carries one, so it is there with no network. Lake, Lean's build "
			+ "tool, fetches with it too.",
		"sources": {
			"linux-x86_64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-ubuntu-x64\\.tar\\.gz$"},
			"linux-arm64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-ubuntu-arm64\\.tar\\.gz$"},
			"macos-arm64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-macOS-arm64\\.tar\\.gz$"},
			"macos-x86_64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-macOS-x64\\.tar\\.gz$"},
			"windows-x86_64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-windows-x64\\.tar\\.gz$"},
			"windows-arm64": {"via": "github", "repo": "desktop/dugite-native",
				"asset": "^dugite-native-v([0-9.]+)-[0-9a-f]+-windows-arm64\\.tar\\.gz$"},
		},
		"site": "https://github.com/desktop/dugite-native",
	},
	{
		"key": "tex",
		"name": "TeX (TinyTeX)",
		"kind": KIND_FETCHED,
		"provides": ["latex", "pdflatex", "kpsewhich"],
		"tree": true,
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"size": "~55 MB (~250 MB on Windows), ~190 MB installed",
		"used_for": "TeX itself: it lays out every formula and drawing a table show's pen writes on a "
			+ "page (hosts/math/typeset.py) - and the labels of a Letter's sketches - and sets a book's pages. "
			+ "TinyTeX's small build of TeX Live, its newest monthly release. Downloaded the first time a "
			+ "show, a Letter or a book needs it.",
		"sources": {
			"linux-x86_64": {"via": "github", "repo": "rstudio/tinytex-releases",
				"asset": "^TinyTeX-1-linux-x86_64-v([0-9.]+)\\.tar\\.xz$"},
			"linux-arm64": {"via": "github", "repo": "rstudio/tinytex-releases",
				"asset": "^TinyTeX-1-linux-arm64-v([0-9.]+)\\.tar\\.xz$"},
			"macos-arm64": {"via": "github", "repo": "rstudio/tinytex-releases",
				"asset": "^TinyTeX-1-darwin-v([0-9.]+)\\.tar\\.xz$"},
			"macos-x86_64": {"via": "github", "repo": "rstudio/tinytex-releases",
				"asset": "^TinyTeX-1-darwin-v([0-9.]+)\\.tar\\.xz$"},
			"windows-x86_64": {"via": "github", "repo": "rstudio/tinytex-releases",
				"asset": "^TinyTeX-v([0-9.]+)\\.zip$"},
		},
		"unsupported": {"windows-arm64": "TinyTeX publishes no build for Windows on ARM"},
		"site": "https://yihui.org/tinytex/",
	},
	{
		"key": "lean",
		"name": "Lean",
		"kind": KIND_FETCHED,
		"provides": ["lean", "lake"],
		"tree": true,
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"size": "~930 MB, ~3.4 GB installed",
		"used_for": "The Lean theorem prover, for the formal check of a problem a table show works. "
			+ "Not Lean's newest release but the one the newest Mathlib release is built for - and "
			+ "that the Lean REPL has a release for too - so the three always agree. Downloaded the "
			+ "first time an episode's problem is a proof.",
		"sources": {
			"linux-x86_64": {"via": "lean", "asset": "^lean-([0-9.]+)-linux\\.zip$"},
			"linux-arm64": {"via": "lean", "asset": "^lean-([0-9.]+)-linux_aarch64\\.zip$"},
			"macos-arm64": {"via": "lean", "asset": "^lean-([0-9.]+)-darwin_aarch64\\.zip$"},
			"macos-x86_64": {"via": "lean", "asset": "^lean-([0-9.]+)-darwin\\.zip$"},
			"windows-x86_64": {"via": "lean", "asset": "^lean-([0-9.]+)-windows\\.zip$"},
		},
		"unsupported": {"windows-arm64": "Lean publishes no build for Windows on ARM"},
		"site": "https://lean-lang.org/",
	},
]

## What ghost builds for itself with uv. `python` is installed at launch; each environment the first time its feature is used,
## from `requirements` (a file) or `packages` (inline), then checked by importing `imports` and, where it says `tries` (one of
## ghost's hosts and its arguments, `{models}` the models' folder), by that run once: an update that does not pass is put back as
## it was. `post` runs with the environment's Python after the packages land, and `files` are data downloaded beside it.
## `unsupported` names the machines its wheels do not exist for, so they are told why instead of watching an install fail. A row
## with `workbench` is a Lake project instead, built on ghost's own Lean from the template folder it names (see [method
## Provision.workbench_ready]).
const MANAGED := [
	{
		"key": "python",
		"name": "Python",
		"kind": KIND_MANAGED,
		"tier": TIER_FEATURE,
		"size": "~35 MB",
		"used_for": "The interpreter every environment below runs on: CPython's newest patch of "
			+ "the version Ghost Notes targets, installed by uv into its own directory - never onto "
			+ "PATH or into the system.",
	},
	{
		"key": "voice_venv",
		"name": "Voice environment",
		"kind": KIND_MANAGED,
		"path": "user://voice_venv",
		"requirements": "res://hosts/voice/requirements.txt",
		"imports": "onnxruntime, numpy, espeakng_loader, phonemizer, nltk",
		"size": "~320 MB",
		"unsupported": {"macos-x86_64": "onnxruntime publishes no build for Intel Macs"},
		"used_for": "onnxruntime, numpy and the eSpeak phonemizer for the Generative voice. "
			+ "Built the first time you open Generative.",
	},
	{
		"key": "voice_gpu_venv",
		"name": "Voice environment (graphics card)",
		"kind": KIND_MANAGED,
		"path": "user://voice_gpu_venv",
		"requirements": "res://hosts/voice/requirements_gpu.txt",
		"imports": "onnxruntime, numpy, espeakng_loader, phonemizer, nltk",
		"size": "~1.5 GB, ~2.5 GB installed",
		"unsupported": {
			"macos-arm64": "CUDA does not run on a Mac",
			"macos-x86_64": "CUDA does not run on a Mac",
			"windows-arm64": "onnxruntime publishes no CUDA build for Windows on ARM",
		},
		"used_for": "The voice environment with onnxruntime's CUDA build and NVIDIA's CUDA and cuDNN "
			+ "libraries, so Kokoro and Piper voices are made on an NVIDIA graphics card (one whose "
			+ "driver speaks CUDA 13). Built the first time the Voice card's graphics card setting "
			+ "is ticked; the voice falls back to the processor where the card cannot run it.",
	},
	{
		"key": "ytdlp_venv",
		"name": "Download environment",
		"kind": KIND_MANAGED,
		"path": "user://ytdlp_venv",
		"packages": ["yt-dlp[default]>=2026.8.19", "deno>=2.9.7"],
		"imports": "yt_dlp, yt_dlp_ejs",
		"size": "~140 MB",
		"unsupported": {"windows-arm64": "yt-dlp's brotli dependency has no Windows-on-ARM build"},
		"used_for": "yt-dlp, for importing a clip straight from a URL, with Deno to answer "
			+ "YouTube's download challenges (without one, imports crawl at YouTube's punitive "
			+ "throttle). Built the first time you paste a URL into the notes list's field.",
	},
	{
		"key": "capture_venv",
		"name": "Page-capture environment",
		"kind": KIND_MANAGED,
		"path": "user://capture_venv",
		"requirements": "res://hosts/capture/requirements.txt",
		"imports": "playwright",
		"post": [{"label": "downloading Chromium", "args": ["-m", "playwright", "install", "chromium"]}],
		"size": "~150 MB, and Chromium ~170 MB",
		"used_for": "Playwright and its Chromium, for the tablet format's REAL pages: a url the "
			+ "chapter writes nothing under is captured from the web once, as a picture. Built the "
			+ "first time you press Capture on one.",
	},
	{
		"key": "face_venv",
		"name": "Body/face-tracking environment",
		"kind": KIND_MANAGED,
		"path": "user://face_venv",
		"requirements": "res://hosts/face/requirements.txt",
		"imports": "mediapipe, cv2, numpy",
		"files": [
			{"key": "face_model", "name": "face model", "file": "face_landmarker.task",
				"url": "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task",
				"sha256": "64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff",
				"size": 3758596},
			{"key": "pose_model", "name": "pose model", "file": "pose_landmarker_full.task",
				"url": "https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task",
				"sha256": "5134a3aad27a58b93da0088d431f366da362b44e3ccfbe3462b3827a839011b1",
				"size": 9398198},
		],
		"size": "~520 MB",
		"unsupported": {
			"macos-x86_64": "mediapipe publishes no build for Intel Macs",
			"windows-arm64": "opencv-contrib-python has no Windows-on-ARM build",
		},
		"used_for": "MediaPipe and its two models, for the Masking clown effect's 478-point face "
			+ "landmarks and the umbra effect's person silhouette and 33 body landmarks. ONE "
			+ "environment for both. Built the first time a clown or umbra layer plays.",
	},
	{
		"key": "speech_venv",
		"name": "Speech-recognition environment",
		"kind": KIND_MANAGED,
		"path": "user://speech_venv",
		"requirements": "res://hosts/speech/requirements.txt",
		"imports": "faster_whisper, ctranslate2",
		"files": [
			{"key": "whisper_model", "name": "speech model", "file": "whisper-base.en/model.bin",
				"url": "https://huggingface.co/Systran/faster-whisper-base.en/resolve/3d3d5dee26484f91867d81cb899cfcf72b96be6c/model.bin",
				"sha256": "2a166925539a16005f14ff328359f9b9adb9dc4fb631bb3b227526862e93e2ef",
				"size": 145216508},
			{"key": "whisper_config", "name": "speech model's settings", "file": "whisper-base.en/config.json",
				"url": "https://huggingface.co/Systran/faster-whisper-base.en/resolve/3d3d5dee26484f91867d81cb899cfcf72b96be6c/config.json",
				"sha256": "f3bc3821e9fc76a27bae538e11ae5b677dcdd352b4600429ce7951d398569aeb",
				"size": 2227},
			{"key": "whisper_tokenizer", "name": "speech model's tokenizer", "file": "whisper-base.en/tokenizer.json",
				"url": "https://huggingface.co/Systran/faster-whisper-base.en/resolve/3d3d5dee26484f91867d81cb899cfcf72b96be6c/tokenizer.json",
				"sha256": "929c5252409436dce1b38a75d1abbcb5e132d170d8e324e4e04ed915fa2d22df",
				"size": 2128466},
			{"key": "whisper_vocabulary", "name": "speech model's vocabulary", "file": "whisper-base.en/vocabulary.txt",
				"url": "https://huggingface.co/Systran/faster-whisper-base.en/resolve/3d3d5dee26484f91867d81cb899cfcf72b96be6c/vocabulary.txt",
				"sha256": "ff77588746d3a2595d32ab5b69ffd7b95ce2441ac57533cb66fc3eb575a115cf",
				"size": 422309},
		],
		"size": "~420 MB, and its model ~150 MB",
		"used_for": "faster-whisper and Whisper's small English model (MIT), for the words an actor says "
			+ "in their own videos and when - the captions a video without them never had - from which a "
			+ "Likeness learns their mouth for each sound. On the processor, about seven times faster than "
			+ "the footage plays. Built the first time an actor's videos have no captions.",
	},
	{
		"key": "voice_convert_venv",
		"name": "Voice-conversion environment",
		"kind": KIND_MANAGED,
		"path": "user://voice_convert_venv",
		"requirements": "res://hosts/voice/requirements_convert.txt",
		"imports": "torch, torchaudio, scipy, safetensors, jsonargparse",
		"tries": ["res://hosts/voice/convert.py", "--models", "{models}", "--check"],
		"files": [
			# Kanade (MIT by its README and its model card; its transformer.py is adapted from Meta's Llama 3, under that
			# license), its code a file at a time since ghost builds no package from source; Vocos (MIT) the same way, its
			# package asking for an encodec that is only source; WavLM Base+ (MIT, as torchaudio publishes it)
			{"key": "kanade_model", "name": "voice conversion model", "file": "kanade/model.safetensors",
				"url": "https://huggingface.co/frothywater/kanade-25hz/resolve/16c9a61ff94a1a197306ab0d4c71865a2ffafbd1/model.safetensors",
				"sha256": "9ee2aaa14410de9cf6ae5d71d5aa438f0f20218f617216da6b7e522b46229aa5",
				"size": 470907692},
			{"key": "kanade_config", "name": "its settings", "file": "kanade/config.yaml",
				"url": "https://huggingface.co/frothywater/kanade-25hz/resolve/16c9a61ff94a1a197306ab0d4c71865a2ffafbd1/config.yaml",
				"sha256": "a840e3387b0396c7da582ac56fd7991e9f9e840dcee861261f605d1189d0f9c5",
				"size": 2984},
			{"key": "kanade_vocoder", "name": "its vocoder", "file": "kanade/vocos.bin",
				"url": "https://huggingface.co/charactr/vocos-mel-24khz/resolve/0feb3fdd929bcd6649e0e7c5a688cf7dd012ef21/pytorch_model.bin",
				"sha256": "97ec976ad1fd67a33ab2682d29c0ac7df85234fae875aefcc5fb215681a91b2a",
				"size": 54365991},
			{"key": "kanade_hearing", "name": "the model it hears speech by",
				"file": "kanade/torch/hub/checkpoints/wavlm_base_plus.pth",
				"url": "https://download.pytorch.org/torchaudio/models/wavlm_base_plus.pth",
				"sha256": "136a3e720c04f2c77bf7a4dc6a3868b14d5a2c145a988114b733cb1a8428be98",
				"size": 377604347},
			{"key": "kanade_src_init", "name": "voice conversion model's code (init)",
				"file": "kanade/source/kanade_tokenizer/__init__.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/__init__.py",
				"sha256": "860781ff9922d6140b5876a1a6ba33c44a5ca7cd9d47ed53656bbed8e4525992",
				"size": 250},
			{"key": "kanade_src_model", "name": "voice conversion model's code (model)",
				"file": "kanade/source/kanade_tokenizer/model.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/model.py",
				"sha256": "86324feaf354c9ac502948e1f7ebcd2c9f31066f79730c4339a29588c68e921d",
				"size": 24747},
			{"key": "kanade_src_util", "name": "voice conversion model's code (util)",
				"file": "kanade/source/kanade_tokenizer/util.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/util.py",
				"sha256": "ce044304cf8903651b17d40d767bfae19cd11b1b4636adbea5704c6c3960cf63",
				"size": 3587},
			{"key": "kanade_src_adaln_zero", "name": "voice conversion model's code (adaln_zero)",
				"file": "kanade/source/kanade_tokenizer/module/adaln_zero.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/adaln_zero.py",
				"sha256": "337084c5294cb22ca7e979474860bcddc32e9ed694abd8eaaa499f53604fcc3f",
				"size": 2157},
			{"key": "kanade_src_convnext", "name": "voice conversion model's code (convnext)",
				"file": "kanade/source/kanade_tokenizer/module/convnext.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/convnext.py",
				"sha256": "50930f313ba3b7329085eeb1c66a4f4a25ff732bcfd1e67d2df0ffed97ea987b",
				"size": 4424},
			{"key": "kanade_src_fsq", "name": "voice conversion model's code (fsq)",
				"file": "kanade/source/kanade_tokenizer/module/fsq.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/fsq.py",
				"sha256": "700dcdae12ffb68e973bcd6a3e1401dbcb858cd7605fe9e8c2753fa9ebca79c5",
				"size": 5123},
			{"key": "kanade_src_global_encoder", "name": "voice conversion model's code (global_encoder)",
				"file": "kanade/source/kanade_tokenizer/module/global_encoder.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/global_encoder.py",
				"sha256": "f12944af055dc5ba55156e4aaa520c1b9fb1a0b63da6f2090f6ab8d21aab21cc",
				"size": 2354},
			{"key": "kanade_src_postnet", "name": "voice conversion model's code (postnet)",
				"file": "kanade/source/kanade_tokenizer/module/postnet.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/postnet.py",
				"sha256": "c0dba9ee7302b706a2795911583dc39a5df6e18adca4e22a9b43592e49b89484",
				"size": 2062},
			{"key": "kanade_src_ssl_extractor", "name": "voice conversion model's code (ssl_extractor)",
				"file": "kanade/source/kanade_tokenizer/module/ssl_extractor.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/ssl_extractor.py",
				"sha256": "16f4ce1aac22a2ef2a497cc5163a54a1908665016b86229fc496b8365ec623bb",
				"size": 3999},
			{"key": "kanade_src_transformer", "name": "voice conversion model's code (transformer)",
				"file": "kanade/source/kanade_tokenizer/module/transformer.py",
				"url": "https://raw.githubusercontent.com/frothywater/kanade-tokenizer/961f20bf892c59f391d0b6c5f7b88e70ed919b99/src/kanade_tokenizer/module/transformer.py",
				"sha256": "e029200e81e08dc615c22b127734bacf0408b028af9d243584ffa0a83fdce47e",
				"size": 21791},
			{"key": "vocos_src_heads", "name": "vocoder's code (heads)", "file": "kanade/source/vocos/heads.py",
				"url": "https://raw.githubusercontent.com/gemelo-ai/vocos/11b4628853c9e79dbc4577b01ecb02cfbc78255d/vocos/heads.py",
				"sha256": "1ae5389805e63a77eaaf36502396591e34e0d92ccc4ae94e69e3f495f551a38d",
				"size": 6373},
			{"key": "vocos_src_models", "name": "vocoder's code (models)", "file": "kanade/source/vocos/models.py",
				"url": "https://raw.githubusercontent.com/gemelo-ai/vocos/11b4628853c9e79dbc4577b01ecb02cfbc78255d/vocos/models.py",
				"sha256": "7031a1e223678cfeb522046f7e179e3ff9efd70aa32f969a4234880b59be1b71",
				"size": 4549},
			{"key": "vocos_src_modules", "name": "vocoder's code (modules)", "file": "kanade/source/vocos/modules.py",
				"url": "https://raw.githubusercontent.com/gemelo-ai/vocos/11b4628853c9e79dbc4577b01ecb02cfbc78255d/vocos/modules.py",
				"sha256": "1132b0081333cc4abe1c36b2bd709185ceaa243519ea8903bec7ab08e67d5d64",
				"size": 7832},
			{"key": "vocos_src_spectral_ops", "name": "vocoder's code (spectral_ops)",
				"file": "kanade/source/vocos/spectral_ops.py",
				"url": "https://raw.githubusercontent.com/gemelo-ai/vocos/11b4628853c9e79dbc4577b01ecb02cfbc78255d/vocos/spectral_ops.py",
				"sha256": "5577771daae83a9ffc6df3f1a3ce7f3f9c2543562c8ca3f5aff740ee2b515682",
				"size": 8081},
		],
		"size": "~3 GB, ~5.6 GB installed, and its models ~1 GB",
		"unsupported": {"macos-x86_64": "PyTorch publishes no build for Intel Macs"},
		"used_for": "PyTorch and Kanade, a voice conversion model, for a script's line an actor never recorded: said by the "
			+ "voice's own reader, then given the actor's voice from a few seconds of their bank. On the processor, or on an "
			+ "NVIDIA graphics card while the Voice card's graphics card setting is ticked. Built the first time a voice asks "
			+ "for it (its Other lines, on the Voice card).",
	},
	{
		"key": "voice_train_venv",
		"name": "Voice-training environment",
		"kind": KIND_MANAGED,
		"path": "user://voice_train_venv",
		"requirements": "res://hosts/voice/train/requirements.txt",
		"imports": "piper.train.vits.lightning, torch, lightning, numba",
		"files": [
			{"key": "voice_base", "name": "base voice", "file": "piper-john-medium/john-2599.ckpt",
				"url": "https://huggingface.co/datasets/rhasspy/piper-checkpoints/resolve/37d1bea250e21ca0d617818d2bef1db724edb80c/en/en_US/john/medium/john-2599.ckpt",
				"sha256": "729c2da11c833fb6f890e614e4fca8584b6dc503081984d2c9ac82db55da9a4b",
				"size": 845898697},
			{"key": "voice_base_config", "name": "base voice's settings", "file": "piper-john-medium/config.json",
				"url": "https://huggingface.co/datasets/rhasspy/piper-checkpoints/resolve/37d1bea250e21ca0d617818d2bef1db724edb80c/en/en_US/john/medium/config.json",
				"sha256": "af60f177b6b550f3d7a302720c0fb89e7f94a82b5dca464775ef63b1c69ba09a",
				"size": 4965},
			# Kokoro, taught here (hosts/voice/train/kokoro_voice.py): hexgrad's PyTorch checkpoint (Apache-2.0), its
			# config, and the pack a voice starts from (onnx-community's af_heart, the voice host's own)
			{"key": "kokoro_model", "name": "Kokoro's weights", "file": "kokoro-82m/kokoro-v1_0.pth",
				"url": "https://huggingface.co/hexgrad/Kokoro-82M/resolve/f3ff3571791e39611d31c381e3a41a3af07b4987/kokoro-v1_0.pth",
				"sha256": "496dba118d1a58f5f3db2efc88dbdc216e0483fc89fe6e47ee1f2c53f18ad1e4",
				"size": 327212226},
			{"key": "kokoro_config", "name": "Kokoro's settings", "file": "kokoro-82m/config.json",
				"url": "https://huggingface.co/hexgrad/Kokoro-82M/resolve/f3ff3571791e39611d31c381e3a41a3af07b4987/config.json",
				"sha256": "5abb01e2403b072bf03d04fde160443e209d7a0dad49a423be15196b9b43c17f",
				"size": 2351},
			{"key": "kokoro_base", "name": "Kokoro's starting voice", "file": "kokoro-82m/af_heart.bin",
				"url": "https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX-timestamped/resolve/dd4401a9add81ac692d20e240d22ec9dda82cc29/voices/af_heart.bin",
				"sha256": "d583ccff3cdca2f7fae535cb998ac07e9fcb90f09737b9a41fa2734ec44a8f0b",
				"size": 522240},
			# The speech check (hosts/speech/agree.py, read by the speech environment): Whisper medium.en, which heard all
			# 79 clean clips of soft speech as written where base.en and small.en heard 32 and 50
			{"key": "whisper_medium", "name": "the careful speech model", "file": "whisper-medium.en/model.bin",
				"url": "https://huggingface.co/Systran/faster-whisper-medium.en/resolve/a29b04bd15381511a9af671baec01072039215e3/model.bin",
				"sha256": "11b220779aea4c6f3ce9d2549c8a95ea869ed84066864b999531ef53e594fe5b",
				"size": 1527904330},
			{"key": "whisper_medium_config", "name": "its settings", "file": "whisper-medium.en/config.json",
				"url": "https://huggingface.co/Systran/faster-whisper-medium.en/resolve/a29b04bd15381511a9af671baec01072039215e3/config.json",
				"sha256": "4a1848ebabe7938d9797c15a2e8e4ce1d36e6fd4a43d096ae5955257c67c7962",
				"size": 2643},
			{"key": "whisper_medium_tokenizer", "name": "its tokenizer", "file": "whisper-medium.en/tokenizer.json",
				"url": "https://huggingface.co/Systran/faster-whisper-medium.en/resolve/a29b04bd15381511a9af671baec01072039215e3/tokenizer.json",
				"sha256": "929c5252409436dce1b38a75d1abbcb5e132d170d8e324e4e04ed915fa2d22df",
				"size": 2128466},
			{"key": "whisper_medium_vocabulary", "name": "its vocabulary", "file": "whisper-medium.en/vocabulary.txt",
				"url": "https://huggingface.co/Systran/faster-whisper-medium.en/resolve/a29b04bd15381511a9af671baec01072039215e3/vocabulary.txt",
				"sha256": "ff77588746d3a2595d32ab5b69ffd7b95ce2441ac57533cb66fc3eb575a115cf",
				"size": 422309},
		],
		"size": "~6 GB, and its base voice ~850 MB",
		"unsupported": {
			"macos-arm64": "a voice is trained on an NVIDIA graphics card (CUDA), which a Mac has none of",
			"macos-x86_64": "a voice is trained on an NVIDIA graphics card (CUDA), which a Mac has none of",
			"windows-x86_64": "PyPI's PyTorch for Windows has no CUDA build",
			"windows-arm64": "PyPI's PyTorch for Windows has no CUDA build",
		},
		"used_for": "PyTorch with CUDA, for someone's own voice on the graphics card: Kokoro taught their "
			+ "speech by Ghost Notes' own loop (the Voice training card), or - an actor's - Piper's trainer (GPL; "
			+ "fetched, never shipped) fine-tuning a public-domain voice (John, LibriVox); an hour or so either "
			+ "way, then written as a voice the voice host plays. Built the first time a Voice step runs.",
	},
	{
		"key": "math_venv",
		"name": "Math environment",
		"kind": KIND_MANAGED,
		"path": "user://math_venv",
		"requirements": "res://hosts/math/requirements.txt",
		"imports": "fontTools, svgelements",
		"size": "~16 MB",
		"used_for": "fontTools, for hosts/math/typeset.py: it reads TeX's fonts for each glyph's name "
			+ "(and its outline, for a glyph no hand draws), so the pen writes what TeX laid out; and "
			+ "svgelements, which reads a drawing's SVG for the pen (hosts/math/figure.py) - a table "
			+ "show's drawings and a Letter's sketches. Built the first time a show or a Letter needs it.",
	},
	{
		"key": "paint_venv",
		"name": "Painter environment",
		"kind": KIND_MANAGED,
		"path": "user://paint_venv",
		"requirements": "res://hosts/paint/requirements.txt",
		"imports": "numpy, scipy, PIL",
		"size": "~150 MB",
		"used_for": "numpy, SciPy and Pillow, for the painter at the table (hosts/paint/run.py): "
			+ "a show's approved picture painted again in layers, each laid with real marks. Built "
			+ "the first time a table show paints its layers.",
	},
	{
		"key": "puppet_venv",
		"name": "Puppet environment",
		"kind": KIND_MANAGED,
		"path": "user://puppet_venv",
		"requirements": "res://hosts/puppet/requirements.txt",
		"imports": "numpy, scipy, PIL",
		"size": "~150 MB",
		"used_for": "numpy, SciPy and Pillow, for making a drawing a puppet (hosts/puppet/rig.py): "
			+ "cut off its paper, meshed, and weighted to the skeleton an agent placed on it. Built the first "
			+ "time a cartoon rigs a character.",
	},
	{
		"key": "music_venv",
		"name": "Music environment",
		"kind": KIND_MANAGED,
		"path": "user://music_venv",
		"requirements": "res://hosts/music/requirements.txt",
		"imports": "numpy, scipy",
		"size": "~170 MB",
		"used_for": "numpy and SciPy, for a composed Sound (hosts/music/render.py): every part "
			+ "synthesized from oscillators, noise and filters and mixed in one room - and a song file read for its "
			+ "patterns (analyze.py): its tempo, key, chords, form, drums and sung melody, never its sound. Built the "
			+ "first time a composed Sound is made.",
	},
	{
		"key": "compute_venv",
		"name": "Compute environment",
		"kind": KIND_MANAGED,
		"path": "user://compute_venv",
		"requirements": "res://hosts/compute/requirements.txt",
		"imports": "numpy, scipy, sympy",
		"size": "~220 MB",
		"used_for": "numpy, SciPy and SymPy, for the code a table show's solver RUNS "
			+ "(hosts/compute/run.py): a simulation, a fit, a derivation or a small model trained, "
			+ "inside a sandbox (bubblewrap), its numbers kept for the drawings on a page. Built the "
			+ "first time a solver works where the sandbox is installed.",
	},
	{
		"key": "mathlib",
		"name": "Mathlib",
		"kind": KIND_MANAGED,
		"workbench": "res://hosts/math/lean",
		"size": "~7.5 GB",
		"unsupported": {"windows-arm64": "Lean publishes no build for Windows on ARM"},
		"used_for": "Mathlib, Lean's library of mathematics, downloaded already compiled, and the "
			+ "Lean REPL built against it: the workbench every proof a table show works is checked "
			+ "in. Lake fetches them with git; Mathlib's cache tool downloads with curl. Built the "
			+ "first time an episode's problem is a proof, and moved to each new Mathlib release.",
	},
	{
		"key": "voices",
		"name": "Voice models (Piper)",
		"kind": KIND_MANAGED,
		"check": "voices",
		"size": "~60 MB each",
		"used_for": "The neural voices themselves, fetched per voice from Hugging Face the first "
			+ "time one is selected. Data, not code - the models are MIT-tagged and no GPL Piper "
			+ "code is installed (see hosts/voice/requirements.txt).",
	},
]

## Programs that stay the machine's own. `bins` are candidate names, first hit wins; `install` is
## keyed by platform, because a hint that names the wrong package manager is worse than none.
const TOOLS := [
	{
		"key": "setpriv",
		"name": "setpriv (util-linux)",
		"bins": ["setpriv"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"platforms": ["linux"],
		"used_for": "Binds every background program (ffmpeg, the voice host, a render) to Ghost Notes "
			+ "at the kernel level, so they die with it even when it is killed outright. Without it "
			+ "they are only cleaned up on a clean quit - see subprocess.gd. Part of util-linux, "
			+ "which every distribution installs.",
		"install": {
			"linux": "sudo pacman -S util-linux   ·   sudo apt install util-linux   (needs 2.33+ for --pdeathsig)",
		},
		"site": "https://github.com/util-linux/util-linux",
	},
	{
		"key": "fallocate",
		"name": "fallocate (util-linux)",
		"bins": ["fallocate"],
		"no_version": true,
		"tier": TIER_FEATURE,
		"platforms": ["linux"],
		"used_for": "Keeping a video export's scratch file SMALL: the render's AVI is encoded as it "
			+ "is written, and the part already encoded is released from disk as it goes (a "
			+ "punched hole), so the intermediate never grows past a few seconds of video. Without "
			+ "it the scratch file grows to the whole film before it is deleted.",
		"install": {
			"linux": "part of util-linux - installed on every mainstream distribution",
		},
		"site": "https://github.com/util-linux/util-linux",
	},
	{
		"key": "bwrap",
		"name": "bubblewrap",
		"bins": ["bwrap"],
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"platforms": ["linux"],
		"used_for": "The sandbox a table show's solver's code runs in (hosts/compute/run.py): its own view "
			+ "of the files - the system's libraries read-only, one folder to write in, nothing of "
			+ "yours - and no network. Without it the solver cannot run code, and its episodes are "
			+ "proofs in Lean only. Flatpak uses it, so most desktops have it already.",
		"install": {
			"linux": "sudo pacman -S bubblewrap   ·   sudo apt install bubblewrap   ·   sudo dnf install bubblewrap",
		},
		"site": "https://github.com/containers/bubblewrap",
	},
	{
		"key": "xvfb",
		"name": "xvfb-run",
		"bins": ["xvfb-run"],
		"no_version": true,
		"tier": TIER_FEATURE,
		"platforms": ["linux"],
		"used_for": "Giving a video export a display of its own, so the recording cannot be frozen "
			+ "by the desktop: Godot stops rendering whenever the compositor stops drawing its "
			+ "window, and the movie writer then re-captures the last frame while the audio keeps "
			+ "advancing. Also what the pixel-readback gates in tests/ use (tests/run_quiet.sh), so "
			+ "no window ever appears for those. An X server, so it stays the system's to install.",
		"install": {
			"linux": "sudo pacman -S xorg-server-xvfb   ·   sudo apt install xvfb   ·   sudo dnf install xorg-x11-server-Xvfb",
		},
		"site": "https://www.x.org/",
	},
	{
		"key": "browser",
		"name": "Chromium (or Chrome, Brave, Edge)",
		"bins": ["chromium", "chromium-browser", "google-chrome-stable", "google-chrome", "brave", "brave-browser",
			"microsoft-edge", "microsoft-edge-stable", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
			"/Applications/Chromium.app/Contents/MacOS/Chromium",
			"/Applications/Brave Browser.app/Contents/MacOS/Brave Browser",
			"/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
			"C:/Program Files/Google/Chrome/Application/chrome.exe",
			"C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"],
		"no_version": true,
		"tier": TIER_EXTRA,
		"used_for": "The browser behind the globe at the bottom right, where signing in to YouTube and TikTok opens too, and TikTok's own upload page, opened in a window of Ghost Notes' own with the video and caption filled in, for "
			+ "you to look over and post. It runs on a profile kept apart from your own browser's, so you sign in there once.",
		"install": {
			"linux": "sudo pacman -S chromium   ·   sudo apt install chromium   ·   sudo dnf install chromium",
			"macos": "brew install --cask google-chrome",
			"windows": "part of Windows 10 and later (Microsoft Edge)",
		},
		"site": "https://www.chromium.org/getting-involved/download-chromium/",
	},
	{
		"key": "nvidia_smi",
		"name": "nvidia-smi",
		"bins": ["nvidia-smi"],
		"no_version": true,
		"tier": TIER_EXTRA,
		"platforms": ["linux"],
		"used_for": "Telling how much memory an NVIDIA graphics card has free, so a second Ghost Notes open beside the first takes "
			+ "only its share. Part of NVIDIA's driver; without it the card is taken to have room.",
		"install": {
			"linux": "comes with NVIDIA's proprietary driver (nvidia-utils)",
		},
		"site": "https://developer.nvidia.com/system-management-interface",
	},
	{
		"key": "curl",
		"name": "curl",
		"bins": ["curl"],
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"used_for": "Mathlib's cache tool downloads the compiled library with it when the Lean "
			+ "workbench is built. Part of macOS and of Windows 10 and later.",
		"install": {
			"linux": "sudo pacman -S curl   ·   sudo apt install curl   ·   sudo dnf install curl",
			"macos": "part of macOS",
			"windows": "part of Windows 10 and later (C:\\Windows\\System32\\curl.exe)",
		},
		"site": "https://curl.se/download.html",
	},
	{
		"key": "tar",
		"name": "tar",
		"bins": ["tar"],
		"version_args": ["--version"],
		"tier": TIER_FEATURE,
		"platforms": ["linux", "macos"],
		"used_for": "Unpacks ghost's own TeX, which TinyTeX publishes as a .tar.xz on Linux and macOS "
			+ "(GNU tar hands the .xz to the xz program; macOS's tar reads it itself). Windows gets a "
			+ "zip, which ghost opens itself.",
		"install": {
			"linux": "sudo pacman -S tar xz   ·   sudo apt install tar xz-utils   ·   sudo dnf install tar xz",
			"macos": "part of macOS",
		},
		"site": "https://www.gnu.org/software/tar/",
	},
	{
		"key": "claude",
		"name": "Claude Code CLI",
		"bins": ["claude"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"used_for": "A writer for the Table mode (its plan, booklet and reading), and the Assistant "
			+ "(the 💬 panel's picker): with it chosen, a note left in the ` feedback console is "
			+ "dispatched to Claude Code as a one-shot fix against this checkout. It keeps its own "
			+ "login, so it stays yours to install, and it runs only when asked.",
		"install": {
			"linux": "curl -fsSL https://claude.ai/install.sh | bash",
			"macos": "curl -fsSL https://claude.ai/install.sh | bash",
			"windows": "irm https://claude.ai/install.ps1 | iex   (PowerShell)   ·   winget install Anthropic.ClaudeCode",
		},
		"site": "https://code.claude.com/docs/en/setup",
	},
	{
		"key": "codex",
		"name": "OpenAI Codex CLI",
		"bins": ["codex"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"used_for": "The Table mode's painter (and a writer it can pick), the pictures the book and "
			+ "notebook media print - both through Codex's built-in image generation - and the "
			+ "Assistant dropdown's Codex option (a ` feedback note dispatched to Codex as a "
			+ "one-shot fix against this checkout). It keeps its own login, so it stays yours to "
			+ "install, and it runs only when asked.",
		"install": {
			"linux": "curl -fsSL https://chatgpt.com/codex/install.sh | sh",
			"macos": "curl -fsSL https://chatgpt.com/codex/install.sh | sh",
			"windows": "npm install -g @openai/codex   (needs Node.js)",
		},
		"site": "https://developers.openai.com/codex/cli",
	},
	{
		"key": "grok",
		"name": "Grok Build CLI (xAI)",
		"bins": ["grok"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"used_for": "xAI's Grok as a writer and a painter: the Table mode's words, and its pictures and "
			+ "the book's and notebook's through Grok's built-in image tools. Run with no memory and none "
			+ "of the setup it would borrow from Claude, Cursor or Codex, and each run's session deleted "
			+ "once it ends. It keeps its own login, so it stays yours to install, and it runs only when asked.",
		"install": {
			"linux": "curl -fsSL https://x.ai/cli/install.sh | bash",
			"macos": "curl -fsSL https://x.ai/cli/install.sh | bash",
			"windows": "irm https://x.ai/cli/install.ps1 | iex   (PowerShell)",
		},
		"site": "https://docs.x.ai/build/overview",
	},
	{
		"key": "muse",
		"name": "Muse CLI (Meta)",
		"bins": ["muse"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"used_for": "Meta's Muse as a writer and an assistant: the Table mode's words through "
			+ "the Muse CLI, and the Assistant dropdown's Muse option (a feedback note dispatched "
			+ "to Muse as a one-shot fix against this checkout). It keeps its own login, so it "
			+ "stays yours to install, and it runs only when asked.",
		"install": {
			"linux": "curl -fsSL https://dev.meta.ai/install.sh | bash",
			"macos": "curl -fsSL https://dev.meta.ai/install.sh | bash",
			"windows": "irm https://dev.meta.ai/install.ps1 | iex   (PowerShell)",
		},
		"site": "https://dev.meta.ai/docs/muse-code",
	},
	{
		"key": "aws",
		"name": "AWS CLI",
		"bins": ["aws"],
		"version_args": ["--version"],
		"tier": TIER_EXTRA,
		"used_for": "Amazon Bedrock, as a writer and a painter: Amazon's own Nova models and the open "
			+ "models Bedrock hosts for the Table mode's words, Stability AI's image models for its "
			+ "pictures and the book's illustrations. Called with your AWS credentials and region (set "
			+ "them with `aws configure`) and billed per token or per picture to your AWS account, so "
			+ "it runs only when asked.",
		"install": {
			"linux": "curl \"https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip\" -o awscliv2.zip && unzip awscliv2.zip && sudo ./aws/install   ·   Arch: sudo pacman -S aws-cli-v2",
			"macos": "brew install awscli   ·   or the installer: https://awscli.amazonaws.com/AWSCLIV2.pkg",
			"windows": "winget install Amazon.AWSCLI   ·   or msiexec.exe /i https://awscli.amazonaws.com/AWSCLIV2.msi",
		},
		"site": "https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html",
	},
]


# --- resolution --------------------------------------------------------------
#
# The hot path: `Subprocess` calls this for every child it starts, so it must be cheap and thread-safe
# (mask_editor and voice_stream start work off the main thread).

static var _resolved := {}          # program name -> absolute path, "" for a known miss
static var _dirs := PackedStringArray()
static var _lock := Mutex.new()


## The absolute path of `prog`, or "" if this machine does not have it. ghost's own copy of a
## fetched program wins over one on the machine: it is the build the features were written against
## (a distribution's FFmpeg can lack libtheora or libx264), and it is the one kept current. Until it
## has downloaded, a copy on the machine stands in. A name that already looks like a path is
## verified and returned as-is, so a caller holding a venv binary can pass it through the same door.
static func resolve(prog: String) -> String:
	if prog.is_empty():
		return ""
	if prog.contains("/") or prog.contains("\\"):
		return prog if FileAccess.file_exists(prog) else ""
	_lock.lock()
	var hit: bool = _resolved.has(prog)
	var cached: String = String(_resolved.get(prog, ""))
	_lock.unlock()
	if hit:
		return cached
	var found := ""
	var key := fetched_key(prog)
	if not key.is_empty():
		found = Provision.tool_path(key, prog)
	if found.is_empty():
		found = _scan_for(prog)
	if found.is_empty():
		found = _ask_the_shell(prog)
	_lock.lock()
	_resolved[prog] = found
	_lock.unlock()
	return found


## Is `prog` available at all? Sugar for the many `if not X: complain` call sites.
static func has(prog: String) -> bool:
	return not resolve(prog).is_empty()


## The [constant FETCHED] row that provides `prog`, "" when ghost does not fetch it.
static func fetched_key(prog: String) -> String:
	for t: Variant in FETCHED:
		if (t["provides"] as Array).has(prog):
			return String(t["key"])
	return ""


## Forget every resolution and re-scan. For the panel's Rescan button, and for the Provisioner once
## a download lands: a program installed while ghost is open should not need a restart.
static func forget_all() -> void:
	_lock.lock()
	_resolved.clear()
	_dirs = PackedStringArray()
	_lock.unlock()


## `OS.execute` with the program resolved first. Returns -1 when it is not installed, which is what
## `OS.execute` returns for an unlaunchable program anyway - so an existing call site keeps its error
## handling when it switches over.
static func execute(prog: String, args: Array, output: Array = [],
		read_stderr := false) -> int:
	if not Capabilities.desktop():
		return -1          # a phone runs no program (see Capabilities)
	var bin := resolve(prog)
	if bin.is_empty():
		return -1
	return OS.execute(bin, args, output, read_stderr)


## Every directory worth looking in: PATH first (it is the user's own statement of intent), then the
## platform's usual install locations, which is where a GUI-launched app finds the things its PATH
## never mentioned.
static func search_dirs() -> PackedStringArray:
	_lock.lock()
	var have := not _dirs.is_empty()
	var out := _dirs
	_lock.unlock()
	if have:
		return out

	var dirs := PackedStringArray()
	var sep := ";" if _is_windows() else ":"
	for d in OS.get_environment("PATH").split(sep, false):
		var s := String(d).strip_edges()
		if not s.is_empty() and not dirs.has(s):
			dirs.append(s)

	var home := _home()
	var extra := PackedStringArray()
	match _platform():
		"macos":
			# Apple Silicon Homebrew, Intel Homebrew, MacPorts - none of which are on a
			# double-clicked app's PATH, which is `/usr/bin:/bin:/usr/sbin:/sbin`.
			extra = PackedStringArray([
				"/opt/homebrew/bin", "/opt/homebrew/sbin", "/usr/local/bin",
				"/opt/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin",
				home.path_join(".local/bin"), home.path_join("bin"),
				home.path_join("homebrew/bin"),
				home.path_join(".grok/bin"),                     # the Grok Build installer
			])
		"windows":
			var local := OS.get_environment("LOCALAPPDATA")
			var progf := OS.get_environment("ProgramFiles")
			var progf86 := OS.get_environment("ProgramFiles(x86)")
			extra = PackedStringArray([
				local.path_join("Microsoft/WindowsApps"),
				home.path_join(".local/bin"),                   # Claude Code's native installer
				home.path_join(".grok/bin"),                    # the Grok Build installer
				home.path_join("scoop/shims"),                  # scoop
				"C:/ProgramData/chocolatey/bin",                # chocolatey
				local.path_join("Microsoft/WinGet/Links"),      # winget shims
				progf.path_join("ffmpeg/bin"), "C:/ffmpeg/bin",
				progf.path_join("nodejs"), progf86.path_join("nodejs"),
				local.path_join("Programs/nodejs"),
				OS.get_environment("APPDATA").path_join("npm"), # npm -g shims
				home.path_join(".deno/bin"),
				"C:/Windows/System32", "C:/Windows",
			])
		_:
			extra = PackedStringArray([
				"/usr/local/bin", "/usr/bin", "/bin", "/usr/local/sbin", "/usr/sbin", "/sbin",
				home.path_join(".local/bin"), home.path_join("bin"),
				"/snap/bin",                                     # snap
				"/var/lib/flatpak/exports/bin",                  # flatpak, system
				home.path_join(".local/share/flatpak/exports/bin"),
				home.path_join(".nix-profile/bin"), "/nix/var/nix/profiles/default/bin",
				home.path_join(".cargo/bin"), home.path_join(".deno/bin"),
				home.path_join(".grok/bin"),                     # the Grok Build installer
				"/opt/bin",
			])
	for d in extra:
		var s := String(d).strip_edges()
		if not s.is_empty() and not dirs.has(s):
			dirs.append(s)

	_lock.lock()
	_dirs = dirs
	_lock.unlock()
	return dirs


## A program inside one of ghost's own virtualenvs. Windows puts them in `Scripts\` with an `.exe`;
## everywhere else it is `bin/` with no suffix. `venv` may be a `user://` path or an absolute one.
static func venv_bin(venv: String, tool_name: String) -> String:
	var root := ProjectSettings.globalize_path(venv) if venv.begins_with("user://") \
		or venv.begins_with("res://") else venv
	if _is_windows():
		var base := root.path_join("Scripts").path_join(tool_name)
		for ext: Variant in [".exe", ".cmd", ".bat", ""]:
			if FileAccess.file_exists(base + ext):
				return base + ext
		return base + ".exe"     # the path it WOULD have, so `file_exists` reads false
	return root.path_join("bin").path_join(tool_name)


## Where the platform wants an application to keep its data. The Python side has to agree with the
## Godot side about where the voice models live without importing any of this.
static func data_dir() -> String:
	match _platform():
		"windows":
			var local := OS.get_environment("LOCALAPPDATA")
			return (local if not local.is_empty() else _home().path_join("AppData/Local")).path_join("ghost")
		"macos":
			return _home().path_join("Library/Application Support/ghost")
		_:
			var xdg := OS.get_environment("XDG_DATA_HOME")
			return (xdg if not xdg.is_empty() else _home().path_join(".local/share")).path_join("ghost")


# --- reporting ---------------------------------------------------------------

## The row for `key`, from whichever table holds it; {} if none does.
static func entry(key: String) -> Dictionary:
	for table: Variant in [FETCHED, MANAGED, TOOLS]:
		for t: Dictionary in table:
			if String(t.get("key", "")) == key:
				return t
	return {}


## Every dependency's current state on disk, in table order: what ghost fetches, what it builds,
## then the machine's own. Each entry carries what the panel and the text report both need -
## `found`, `path`, `version`, `note`, plus the table's own fields. What a job is doing right now is
## [method Provision.state]'s to say; this is what is installed.
##
## This spawns processes (one `--version` per installed program), so it is slow enough to notice on
## a frame - a few hundred milliseconds cold. The panel runs it on a thread; `--deps` runs it inline
## because there is no frame to protect.
static func report(include_dev := true) -> Array:
	var out: Array = []
	for t: Variant in FETCHED:
		out.append(_probe_fetched(t))
	for m: Variant in MANAGED:
		out.append(_probe_managed(m))
	for t: Dictionary in TOOLS:
		if not _on_this_platform(t):
			continue
		if bool(t.get("dev", false)) and not include_dev:
			continue
		out.append(_probe_tool(t))
	return out


## A one-line verdict over `rows`: "" when nothing a feature needs is absent, otherwise what is
## missing. Environments are not counted - they are built when their feature first asks.
static func verdict(rows: Array) -> String:
	var missing: PackedStringArray = []
	for r: Dictionary in rows:
		if int(r.get("tier", TIER_EXTRA)) != TIER_FEATURE or bool(r.get("found", false)):
			continue
		if int(r.get("kind", KIND_TOOL)) == KIND_MANAGED and String(r.get("key", "")) != "python":
			continue
		missing.append(String(r.get("name", "?")))
	if missing.is_empty():
		return ""
	# The header this feeds is one line beside two buttons. Past two names it says how many rather
	# than how long - the list itself is right underneath.
	if missing.size() > 2:
		return "missing %d" % missing.size()
	return "missing: " + ", ".join(missing)


## The whole thing as text - for `--deps`, for the `>_` log, for the clipboard button, and for
## pasting into a bug report. Plain ASCII apart from the status glyphs: it gets copied into
## terminals and issue trackers.
static func format_report(rows: Array = []) -> String:
	if rows.is_empty():
		rows = report()
	var lines: PackedStringArray = []
	lines.append("Ghost Notes - environment report")
	lines.append(describe_host())
	var group := -1
	for r: Dictionary in rows:
		var g := _group_of(r)
		if g != group:
			group = g
			lines.append("")
			lines.append(["Ghost Notes' own, downloaded and kept current:",
				"Ghost Notes' own, built the first time a feature needs it:",
				"From this machine:"][g])
		var glyph := "[ok]" if bool(r.get("found", false)) else \
			("[!!]" if int(r.get("tier", TIER_EXTRA)) == TIER_FEATURE and g != 1 else "[--]")
		var detail := String(r.get("version", ""))
		if detail.is_empty():
			detail = String(r.get("note", ""))
			if g != 2 and not String(r.get("size", "")).is_empty():
				detail += " · " + String(r.get("size", ""))
		lines.append("  %s %-30s %s" % [glyph, String(r.get("name", "?")), detail])
		var p := String(r.get("path", ""))
		if not p.is_empty():
			lines.append("       %s" % p)
	var problems: Array = []
	for r: Dictionary in rows:
		if not bool(r.get("found", false)) and _group_of(r) != 1:
			problems.append(r)
	if not problems.is_empty():
		lines.append("")
		lines.append("Not found:")
		for r: Dictionary in problems:
			lines.append("")
			lines.append("  %s - %s" % [String(r.get("name", "?")),
				"needed for a feature" if int(r.get("tier", TIER_EXTRA)) == TIER_FEATURE
				else "optional"])
			lines.append("    " + String(r.get("used_for", "")))
			if _group_of(r) == 0:
				lines.append("    Ghost Notes downloads this itself at an ordinary launch, or now with: "
					+ "godot --headless --path . -- --provision")
				continue
			var hint := install_hint(r)
			if not hint.is_empty():
				lines.append("    install: " + hint)
			var site := String(r.get("site", ""))
			if not site.is_empty():
				lines.append("    " + site)
	return "\n".join(lines)


## Which of the three groups a row is listed under: 0 fetched (with Python, which is installed at
## launch like them), 1 built on first use, 2 the machine's own.
static func _group_of(r: Dictionary) -> int:
	match int(r.get("kind", KIND_TOOL)):
		KIND_FETCHED:
			return 0
		KIND_MANAGED:
			return 0 if String(r.get("key", "")) == "python" else 1
	return 2


static func group_of(r: Dictionary) -> int:
	return _group_of(r)


## The machine, in one line. Part of every report and of the feedback record, because "works here"
## and "not there" is usually this line.
static func describe_host() -> String:
	var v := Engine.get_version_info()
	var line := "%s %s · %s · Godot %s · %s" % [
		OS.get_name(), OS.get_distribution_name(), Engine.get_architecture_name(),
		String(v.get("string", "?")),
		String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"))]
	# No rendering device under `--headless` (the dummy driver), so this is absent in every test and
	# present in every real run.
	if RenderingServer.get_rendering_device() != null:
		line += " · " + RenderingServer.get_video_adapter_name()
	return line


## A compact machine-readable block for the feedback record. A dispatched fix that can see "this
## user has no ffmpeg" does not have to guess at a Masking bug report that is really a
## missing-dependency report.
static func snapshot() -> Dictionary:
	var rows := report()
	var tools := {}
	for r: Dictionary in rows:
		tools[String(r.get("key", "?"))] = {
			"found": bool(r.get("found", false)),
			"version": String(r.get("version", "")),
			"path": String(r.get("path", "")),
		}
	return {"host": describe_host(), "tools": tools, "missing": verdict(rows)}


## The install line for THIS platform, "" if the table has none for it.
static func install_hint(entry_row: Dictionary) -> String:
	var m: Dictionary = entry_row.get("install", {})
	return String(m.get(_platform(), ""))


## A one-sentence "here is what happens about it" for a table key, for the error message a mode
## shows when it discovers the gap itself - so a failure deep inside a mode says the same thing the
## home screen would have said. For what ghost installs, that is what ghost is doing about it.
static func hint(key: String) -> String:
	var t := entry(key)
	if t.is_empty():
		return ""
	if int(t.get("kind", KIND_TOOL)) != KIND_TOOL:
		return Provision.hint(key)
	var line := install_hint(t)
	if line.is_empty():
		line = String(t.get("site", ""))
	return "Install it with:  %s" % line if not line.is_empty() else ""


# --- probes ------------------------------------------------------------------

static func _probe_tool(t: Dictionary) -> Dictionary:
	var r := t.duplicate(true)
	r["kind"] = KIND_TOOL
	r["found"] = false
	r["path"] = ""
	r["version"] = ""
	r["note"] = ""
	for n: Variant in t.get("bins", []):
		var p := resolve(String(n))
		if p.is_empty():
			continue
		r["found"] = true
		r["path"] = p
		r["bin"] = String(n)
		# `no_version` is for programs that have no version flag at all (xvfb-run answers `--help`
		# with its usage). Present is the whole answer there.
		if not bool(t.get("no_version", false)):
			r["version"] = _version_of(p, t.get("version_args", ["--version"]))
		break
	if not r["found"]:
		r["note"] = "not found"
		return r
	if String(r["version"]).is_empty() and bool(t.get("no_version", false)):
		r["version"] = "installed"
	return r


## ghost's own copy when it has one; until then a copy on the machine stands in, and says so.
static func _probe_fetched(t: Dictionary) -> Dictionary:
	var r := t.duplicate(true)
	var key := String(t["key"])
	var first := String((t["provides"] as Array)[0])
	r["found"] = false
	r["path"] = ""
	r["version"] = ""
	r["note"] = ""
	r["own"] = false
	var why := Provision.unsupported(key)
	if Provision.tool_ok(key):
		r["found"] = true
		r["own"] = true
		r["path"] = Provision.tool_path(key, first)
		r["version"] = String(Provision.installed(key).get("version", ""))
		return r
	var local := _scan_for(first)
	if not local.is_empty():
		r["found"] = true
		r["path"] = local
		r["version"] = _version_of(local, t.get("version_args", ["--version"]))
		r["note"] = "this machine's copy until Ghost Notes' own downloads"
	else:
		r["note"] = why if not why.is_empty() else "downloads at launch"
	return r


static func _probe_managed(m: Dictionary) -> Dictionary:
	var r := m.duplicate(true)
	r["kind"] = KIND_MANAGED
	r["tier"] = int(m.get("tier", TIER_EXTRA))
	r["found"] = false
	r["version"] = ""
	r["path"] = ""
	var key := String(m.get("key", ""))
	var why := Provision.unsupported(key)
	if String(m.get("check", "")) == "voices":
		var dir := data_dir().path_join("voices").path_join("piper")
		r["path"] = dir
		var n := 0
		for f in _dir_files(dir):
			if f.ends_with(".onnx"):
				n += 1
		r["found"] = n > 0
		r["version"] = "%d installed" % n if n > 0 else ""
		r["note"] = "on first use"
		return r
	if key == "python":
		var exe := Provision.python_exe()
		r["found"] = not exe.is_empty()
		r["path"] = exe
		r["version"] = _version_of(exe, ["--version"]) if not exe.is_empty() else ""
		r["note"] = "" if r["found"] else "downloads at launch"
		return r
	if m.has("workbench"):
		r["found"] = Provision.workbench_ready(m)
		r["path"] = Provision.workbench_path(key)
		r["version"] = String(Provision.workbench(key).get("tag", "")) if r["found"] else ""
		if not why.is_empty():
			r["note"] = "not available here"
		elif not r["found"]:
			r["note"] = "rebuilt on next use" if not String(r["path"]).is_empty() else "on first use"
		return r
	var root := ProjectSettings.globalize_path(String(m.get("path", "")))
	r["path"] = root
	r["found"] = Provision.env_ready(m)
	r["version"] = "ready" if r["found"] else ""
	# Short, because it shares a narrow column with version strings. The size and the path are in
	# the detail pane, which has the room.
	if not why.is_empty():
		r["note"] = "not available here"
	elif not r["found"] and FileAccess.file_exists(venv_bin(root, "python")):
		r["note"] = "rebuilt on next use"
	elif not r["found"]:
		r["note"] = "on first use"
	return r


## Run `bin` with `args` and pull a version out of what it says. Reads stderr too: some tools print
## their version there, and a tool that fails to run at all should surface as "no version" rather
## than as a hang or a stray console window.
static func _version_of(bin: String, args: Array) -> String:
	var out: Array = []
	if OS.execute(bin, args, out, true) != 0 or out.is_empty():
		return ""
	var first := String(out[0]).strip_edges().split("\n")[0].strip_edges()
	var re := RegEx.new()
	re.compile("\\d+(?:\\.\\d+)+")
	var m := re.search(first)
	if m != null:
		return m.get_string()
	return first.substr(0, 40)


# --- primitives --------------------------------------------------------------

## The filesystem half of resolution: every candidate name (with every Windows extension) against
## every search directory. No subprocess, so this is the part that is allowed to run on the hot path.
static func _scan_for(prog: String) -> String:
	var names := PackedStringArray([prog])
	if _is_windows() and prog.get_extension().is_empty():
		names = PackedStringArray()
		var pathext := OS.get_environment("PATHEXT")
		if pathext.is_empty():
			pathext = ".COM;.EXE;.BAT;.CMD"
		for ext in pathext.split(";", false):
			names.append(prog + String(ext).strip_edges().to_lower())
		names.append(prog)
	for d in search_dirs():
		for n in names:
			var cand := String(d).path_join(n)
			if FileAccess.file_exists(cand):
				return cand
	return ""


## The fallback, and only ever reached on a miss: ask the OS's own lookup, which can still know
## something the scan does not (a PATH entry behind a symlinked directory the scan normalized
## differently, a shim registered by an app store).
static func _ask_the_shell(prog: String) -> String:
	var out: Array = []
	var finder := "where" if _is_windows() else "which"
	if OS.execute(finder, [prog], out) != 0 or out.is_empty():
		return ""
	var p := String(out[0]).strip_edges().split("\n")[0].strip_edges()
	return p if FileAccess.file_exists(p) else ""


## "linux", "macos" or "windows" - or "android", "ios" or "web", where ghost has no builds: a program it
## downloads cannot run there (Android 10 and later refuse to execute a file from an app's own writable
## storage), so [method Provision.unsupported] answers no for all of them.
static func platform() -> String:
	return _platform()


## A test's way to ask the questions above as another platform would ("android"). Never set in the app.
static var platform_override := ""


static func _platform() -> String:
	if not platform_override.is_empty():
		return platform_override
	match OS.get_name():
		"Windows", "UWP": return "windows"
		"macOS": return "macos"
		"Android": return "android"
		"iOS": return "ios"
		"Web": return "web"
		_: return "linux"


static func _is_windows() -> bool:
	return _platform() == "windows"


## The user's home directory - `HOME`, or `USERPROFILE` on Windows, which has no `HOME`.
static func home() -> String:
	return _home()


static func _home() -> String:
	var h := OS.get_environment("HOME")
	if h.is_empty():
		h = OS.get_environment("USERPROFILE")
	return h


## Does this row apply here at all? A `setpriv` row on a Mac is noise, not a warning.
static func _on_this_platform(t: Dictionary) -> bool:
	var only: Array = t.get("platforms", [])
	return only.is_empty() or only.has(_platform())


static func _dir_files(path: String) -> PackedStringArray:
	var d := DirAccess.open(path)
	return d.get_files() if d != null else PackedStringArray()


## "3.9" < "3.10", which is the whole reason this is not a string compare.
static func version_lt(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x < y
	return false
