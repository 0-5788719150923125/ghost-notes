# The painted surface

**Status.** Built, and the show for it is Joker Motivation. A mask (`FaceForm`) has a painted `skin`. The face is painted first and
checked, then split into layers by the art director and painted layer by layer by the image painter. The painter host
(`hosts/paint/`) lays the layers, and the show plays them from their maps and programs (`TablePaint._from_hosts`). It has run end to
end on one episode. Awaiting the author's eye on a new episode in the app and on the rust mask, and their ear on the voice over the
painting.

## Next
- Finishes in a layered episode. The host lays no gloss, glitter, stones or mist (`export.py` writes them empty). The decorator
  names each beat's region and the finishes a picture does not carry, and the layers are painted beat by beat inside them.
- The work no longer than its words. Acts paced past their passage never show. Either the passages are written to the work's
  length, or the work is shortened (a crackle's hundreds of lines, a long foundation).
- One plan, one canvas everywhere. An episode painted by `PainterTools` without layers is still laid again by the show, not
  replayed from the marks the painter saw.
- The host's sponge made to match the table's. The host prints a disc with pores, but the table's sponge is a real shape with
  sides (`TablePaint._side_touch`), so what the host judged differs from what plays.
- The holds found as a table stands kept beside the episode, keyed by what they are found from, so a second play does not wait
  for them.
- A true distance to the surface near a steep nose, where two readings of depth disagree by a few millimeters.
- A liner put back in its jar stands off its place for a moment.
- Smaller: marks left on the towel by what is wiped on it, and drops running off a sponge as it is wrung.

## Open
- A new episode made from the plan up and watched in the app.
- The rust mask, whose layers were made and painted in the lab.
- How often a hand slips and how much a blend drags (`marks.SLIP_EVERY`, `OVER_EVERY`; `plan.FEATHER_DRAG`, `SMUDGE_DRAG`).
- The voice at its pace and tone over a face being painted.
- How long a painting takes: tens of minutes for one face.
- A tool held over the face hides some of what it paints. If it hides too much, strokes toward the lens could be drawn away
  from it instead, at the cost of longer fills.
