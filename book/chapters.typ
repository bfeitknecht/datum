// datum/chapters.typ — the seven chapters of the almanac.
//
// Each chapter owns a spot ink and a small essay that opens it. The weeks themselves
// live in `weeks.typ` and point here by number.

#let chapters = (
  (
    n: 1,
    name: "Foundations",
    tag: "The sentence",
    subtitle: "ii–V–I, turnarounds, and the blues",
    essay: [
      Jazz harmony is a grammar with very few rules and an enormous literature. Everything
      in this chapter is one sentence: a chord becomes, a chord prepares, a chord resolves.
      The cadence ii–V–I is that sentence in its shortest form, and a turnaround is the
      same sentence with the punctuation moved to the front.
    ],
    note: [
      Play each week in the written key, then in one key up and one down. Do not transpose
      on paper; transpose by thinking about the numerals. That is the whole exercise of the
      first chapter.
    ],
  ),
  (
    n: 2,
    name: "Motion",
    tag: "The cycle",
    subtitle: "Circle-of-fifths tune forms",
    essay: [
      Standards are built from closed loops of falling fifths. Learn the loop once and the
      tune is only a set of decisions about where it starts, where it turns, and how it
      escapes. This chapter is those decisions, one page each.
    ],
    note: [
      The circle of fifths is not a picture to memorise but a direction to feel. When a
      progression feels inevitable, it is almost always moving by fifths; when it feels
      surprising, something has jumped.
    ],
  ),
  (
    n: 3,
    name: "Borrowed Light",
    tag: "The colour",
    subtitle: "Modal interchange and altered dominants",
    essay: [
      A key is a colour, not a cage. The minor mode lends its flats to the major, the major
      lends its blaze to the minor, and dominants borrow everything they can carry. This
      chapter is about the notes that are wrong on paper and right in the ear.
    ],
    note: [
      Every borrowed chord is a small lie told convincingly. Practise the lie until it
      sounds like a truth: that is what a jazz musician means by taste.
    ],
  ),
  (
    n: 4,
    name: "The Blues",
    tag: "The room",
    subtitle: "Twelve bars, and what they became",
    essay: [
      The blues is not a form. It is a way of standing in time: twelve bars of it, with room
      at the end of every phrase. Once you can hear the room, you can play anything in it.
    ],
    note: [
      Slow blues teaches patience, fast blues teaches phrasing. Practise both at the same
      tempo; the difference is in what you leave out.
    ],
  ),
  (
    n: 5,
    name: "Coltrane Changes",
    tag: "The square",
    subtitle: "Major thirds and the divided octave",
    essay: [
      Coltrane's contribution to harmony was arithmetic you can hear. Divide the octave into
      three major thirds, put a dominant in front of each, and the key dissolves into a
      cycle with no home. The tunes in this chapter are all the same machine at different
      speeds.
    ],
    note: [
      Practise these at half tempo with no melody at all. If you cannot hear the three
      tonics as a single object, no amount of notes will help.
    ],
  ),
  (
    n: 6,
    name: "Standards",
    tag: "The repertoire",
    subtitle: "Tunes every player is expected to know",
    essay: [
      A repertoire is a set of shared references. These pages are not transcriptions; they
      are the harmonic furniture of a tune — the parts you are expected to know before
      anyone counts it off.
    ],
    note: [
      Learn each from the recording, not the chart. The chart is a description; the
      recording is the thing.
    ],
  ),
  (
    n: 7,
    name: "Constellations",
    tag: "The lattice",
    subtitle: "Symmetry, hexatonics, and later languages",
    essay: [
      The last chapter is not harder for the sake of it. It is what happens when symmetry
      becomes a compositional principle: the octave divided into three, four, six. Some of
      this music is fifty years old and still sounds like the future.
    ],
    note: [
      Play through this chapter slowly. Nothing here rewards speed; everything here rewards
      hearing the shape before you play the note.
    ],
  ),
)
