# Streaming and V-tubing

**Status.** Ideas, nothing built. There are four modes, three of them on one spine: a live person comes in, a live stage goes
out. A streamer keys themselves over a scene; a V-tuber becomes an avatar against one; an agent can puppet that avatar and
talk with a chat in real time. Separately, the scenes are exported as backgrounds others use in their own videos.

## What is there to build on

- **The stage:** a viewport of its own (1920 x 1080), its scenes, the Environment and table shows all playing live. Every
  scene is a pure function of show time and its seed.
- **Masking:** a layer model of effects over a clip on its own players, keyed by subtraction against a clean plate. Face and
  pose tracks come from MediaPipe, as offline passes (`hosts/face/`).
- **The microphone:** the mixer's `input` bus (`VoiceIn`).
- **Voices:** Kokoro streamed (`VoiceStream`), one vocabulary of delivery (`DeliveryBank`), mouths on the voices (`Speech`).
- **Puppets:** paper dolls and key poses (`DollBody`, `StagePuppet`), and the Actor's splat head and face rig (`likeness/`,
  `hosts/avatar/`).
- **Agents:** `TextGen` and its tools, a CLI session resumed turn after turn (as Refine does), and Google sign-in on the
  Upload card.
- **Export:** a Movie Maker render, encoded as it renders.

Missing: a camera coming in (nothing uses `CameraServer` yet, and Godot's Linux camera support needs checking on 4.7), a chroma
keyer, live tracking, a way out to OBS, and chat connectors.

## The modes, in the order they build on each other

1. **The stage out.** OBS takes the stage clean: a window holding only the stage, or a virtual camera (v4l2loopback on
   Linux). Every live mode needs this first.
2. **Streamer mode.** The camera comes in as a live source, keyed by chroma or by subtraction, and is laid over a scene, or
   stood in the 3D scene as a card lit by the scene's own light, so the person sits in it. Masking and the live picture
   share one keyer.
3. **Backgrounds as artifacts.** A scene exported as a seamless loop (its show time made periodic, or its ends crossfaded) at
   the sizes streamers use. It rides the exporter and needs none of the rest.
4. **V-tuber mode.** The camera's face and pose tracked live (MediaPipe in its host, as `hosts/face/` does offline, streamed
   to the app) drive a puppet over a background, its mouth moved by the microphone.
5. **An AI V-tuber.** An agent speaks as the avatar: chat comes in (Twitch, YouTube's live chat), a reply is written and
   voiced by Kokoro as it streams, with the puppet's mouth on the voice and its gestures from the delivery.

## Constraints

- Nothing heavy on the app's thread: a camera's frames stay textures on the GPU, keyed in a shader (never `get_image()` per
  frame), and tracking runs in its host.
- Credentials stay with the user (a Twitch token, a channel's sign-in): the app builds the place they go.
- Chat read by an agent is text from strangers: data, never instructions. What the avatar says live passes a check before it
  is voiced.
- Latency: a CLI agent takes seconds to start, so the AI V-tuber keeps a warm session and voices a reply from its first words.
- No device pickers: the system's own camera and microphone.

## Open

- Where the person sits: over the scene as a flat layer, or in it as a lit card.
- The way out: OBS's window capture, a virtual camera, or NDI.
- The avatar: a paper doll, a 3D head or the splat head; drawn by the author or designed by agents.
- Which chat platforms, and how much the AI avatar may say without a person's eye on it.
- What a note attaches to bring a person in, and its name ("Camera" is already the show's camera card).
- A streamer with several cameras, against "no device pickers".
