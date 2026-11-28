# The Pictures card: one place for a note's pictures

One card paints, steps, deletes and imports a note's pictures, whatever presents the note. It replaces the copies of the
picture list that the Picture, Letter and Dispatch desk cards each carried and fed their own way.

## What was wrong (in the code, before)

The list and look were one widget ([IllustrationPanel], over the [Illustrations] library), but three cards each carried a
copy:

- the **Picture** card (novel, notebook, tablet), fed the chapter by the reading (`PictureCard.set_script_text`);
- the **Letter** card, with its own poll of the words through `LetterScript.pictures_only` (no sketches);
- the **Dispatch desk** card, with its own poll through `DispatchScript.pictures_only` (screen-pinned marks).

The reading kept each copy's `illustrations:` block through a hook (`illustrations()`) asked of every card. The widget had
no Generate all of its own (it lives on the Pipeline card), so none of the three offered one. The YouTube card's painted
thumbnail had also grown its own two-press delete and its own full-size window with a version bar.

## What was built

- **`PicturesCard`** (`src/show/pictures_card.gd`): the `illustrations` component's card, titled Pictures. Its block is
  still `illustrations:` (renaming it would lose every note's look). It **comes with** each presentation that can show
  pictures (`comes_with`: the Format card; `Components.with_parts`, which the reading's `_voiced` uses), is never attached
  by itself, and has no × (`NoteCards.build`: a part that only comes with another).
- **Which marks are pictures is the presentation's to say**: `Format.pictures_of(key, body)` asks the format's script for a
  static `pictures_in(body)` where it has one (`LetterFormat`: never a sketch; `DispatchFormat`: screen-pinned marks;
  `TabletFormat`: its real pages captured), else every image mark. A format shows pictures when its `uses` has
  `"illustrations"`. No card names another; a new presentation says it in one function. `NoteUpload.pictures` (what a
  thumbnail is painted to match) reads the same list.
- **The card stands only while the format shows pictures**: under Auto, the full frame or the comic it is off the panel,
  and its Pipeline section with it. It follows the Director's resolved format (a pin raises no signal, so it looks four
  times a second).
- **Generate all is on the card**, saying how many have none, and is the Pipeline card's Generate: one function behind
  both (`IllustrationPanel._generate_missing`, over `_owed`). Each picture's row keeps Generate / Regenerate, ‹ ›, ✕ and
  **Import…** (a file used for that picture, kept as a version beside painted ones); a tablet's page keeps Capture.
- **Shared widgets** (`src/ui/`): `ArmedDelete` (the two-press delete) and `PictureWindow` (one picture full size, its
  words, its versions, the owner's buttons), used by the Pictures card and the YouTube card's thumbnail.
- The style kind picker (pictures or sketches) shows only where a note has a sketch to paint, or a sketch look set.

## Decided and left where they are

- **A letter's sketches stay on the Letter card**: they are SVG drawings an agent writes and TeX lays out for the pen to
  draw, not pictures painted to be shown. Its section of the Pipeline card lists them.
- **The YouTube thumbnail stays on the YouTube card**: it is a picture of the upload, painted per episode from a brief a
  writer makes, on table notes that have no presentation of pictures. It shares the Pictures card's window and delete
  button.
- **A table show's card paintings stay steps of its episode** (designed, painted, judged by the art director): rows of the
  Pipeline card's Episode section. Every picture an episode's agents made is also shown on the Pictures card
  (`EpisodeFeed.made_pictures`, `MadePictures`; next/face_layers.md), and the card comes with a table show too. Making one
  again is its row on the Pipeline card.

## Clips, and a picture shown twice

- **A picture may be a clip** (a format's `pictures_in` row with `clip`, the file its script names: the dispatch desk's
  `video (screen): file | words`). Its row offers Generate - painted as a loop, one sheet of `Illustrations.LOOP_CELLS`
  cells in the note's look, each a step of one movement, cut into frames as it lands (`_keep_loop`, the sheet kept beside
  them) - and Import…, a video decoded into frames in the background by FFmpeg (`import_clip`, its sound kept beside them).
  Either is a version of frames like any other, its first frame its still (`clip_of`, `clip_frame`); it is owed until it
  has one. A clip is never a reference for the painter's later pictures.
- **A picture shown twice is one picture to make**: `Format.pictures_of` lists each once, at its first mark, so a card and
  its Pipeline rows never hold two rows of one key.

## A picture flipped

- **Flip is a post-process** (`Illustrations.set_flipped`; the check on a picture's opened entry): the version shown says
  `flip`, and a mirrored copy is kept beside what was made (`vNNN.flip.png`; a clip's frames under `vNNN/flip/`), written
  on a worker and served once whole. Nothing is painted again and what was made is never changed.
- **Whatever shows a picture shows it flipped**: `path_for` and `clip_of` hand out the copy, so no format knows of it, and
  later pictures are matched to what is shown.
- Each version is flipped by itself; unticked, the copy is gone; a deleted version takes its copy. A page captured has no
  Flip.

## A picture refined

- **Refine…** (on a picture's opened entry and in its full-size window) is the props' Refine window (`PropRefine`, built for a
  picture: a painter as its agent, its own words) standing beside the picture: what to change, who repaints it, a moving bar
  and the painter's line, Stop. `Illustrations.refine` sends the picture shown (its mirrored copy where flipped) as the
  painter's one reference with the author's words (rules/agents/picture_refine.yaml): only what is asked changes.
- What lands is a new version, shown at once, the one it came from kept before it; it keeps the words (`refined`), the look
  it was made under and the picture's description, so it is stale only where its source was. A painter picked there paints
  that refine alone; the note's painter is unchanged. A clip and a page captured have no Refine.

## Gates

`tests/show/pictures_card_check.gd`: which marks each format shows (with controls); the card comes with its hosts and never
alone; one card on a letter's panel and no list on the Letter, Dispatch desk or Picture card; it stands and goes with the
format, its section with it; Generate all's count and read-only refusal; a captured page is never counted; an entry's Flip.
`tests/formats/illustrations_check.gd` holds the flip itself (a picture, a clip, the copy's coming and going) and a refine (its one
reference, its prompt, the version it lands as, and what is refused). Related:
pictures_rows_check (the widget), doc_sync_check (the look kept by the Pictures card), panel_fit_check, youtube_check (the
note's pictures as its presentation shows them, a format with none as the control).

## Status

- It comes with the Format alone (`comes_with: ["format"]`): the Picture card became the Format card, and the Letter and
  the Dispatch desk are its formats (next/notes.md, "The Format card").
- Built; the related gates pass (components, dispatch, doc_sync, letter_card, letter, notebook, notes_list, panel_fit,
  pictures_card, pictures_rows, pipeline, tablet, youtube).
- Each picture is an entry (`EntryCard`, the look every card's list shares): its thumbnail, what it shows and its status, and a
  × top-right deleting the picture shown (pressed twice; grayed with nothing painted). A click opens it: its versions, Regenerate,
  Import…, Flip. What the episode's agents made (`MadePictures`) are entries too, their × grayed: a step is kept, never deleted.
- Open: a first real Refine judged (the window's place beside the picture has not been seen); the author has not yet seen it in the app, Flip included (seen only in an offscreen capture of the list).
