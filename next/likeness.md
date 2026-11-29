# Likeness

**Status.** Built: an Actor reads a note in their own room, as a still with a learned model or as Gaussian splats drawn by our own
rasterizer, in their own Piper voice taught from their videos. The Voice training card teaches a voice on its own. The splat head
still underfits. Not yet seen working: an export, and a playlist fetched, heard, cut and taught from the Voice training card. Awaiting
the author's eye on the likeness and ear on the voice.

## Next
- A better fit for the splat head.
- More of their videos. Unwrap each video's face onto the rig's layout, compare videos by their mean unwrapped faces, and let in
  only those that show the same look, weighted by how close they are. Each keeps its own room plate and light gain
  (`scripts/fetch_channel.py` fetches them).
- The actor's Piper voice has their tone but not their clarity, and its misheard words are mostly vowels. The untried fix: teach it
  in its base's own labels (`en`, where `ActorBuilder.VOICE_ESPEAK` says `en-us`).
- A likeness exported and watched; a playlist taught from the Voice training card in the app.
- A disclosure line on the title card. Today only the upload's description carries it.
- Later: a capture session shot for the purpose (a locked camera, one look, a scripted take of each mouth shape, chapters read,
  gestures from rest to rest, one passage as ground truth); a generative voice taught on that reading, judged blind by them; a
  webcam performer through the same MediaPipe.

## Decided
- No generative video and no rented GPUs: every pixel of them comes from their own footage.
- Our own code over a dependency. MediaPipe stays; no gsplat, FLAME, MHR, SAM 3D Body or Audio2Face.

## Open
- The signed license with the actor: the uses named, their approval of each script and render, the term, revocation, who holds
  the actor's folder, deletion at the end, their estate, pay and credit. If they enroll in YouTube's likeness detection, an
  agreement that they file no takedowns against these.
