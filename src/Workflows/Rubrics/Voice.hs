-- |
-- Module      : Workflows.Rubrics.Voice
-- Description : The two voices the prose rows write in — the institutional
--               register and the owner's own — each named once.
--
-- __Provenance.__ @~\/src\/nix\/config\/ai\/skills\/it-voice\/SKILL.md@ (the
-- whole file, compressed) for 'itVoice'; @skills\/smooth\/SKILL.md@'s \"It
-- should yet retain its exalted and high character\", which is that register
-- asked for in one clause and defined nowhere; and @skills\/johnw\/SKILL.md@
-- with its @references\/vocabulary.md@ for 'johnwGenerate' and 'johnwCritique'.
--
-- __The callers, today.__ @prose-smooth@ splices 'itVoice' into its rewrite;
-- @prose-johnw@ drafts under 'johnwGenerate' when it was not given the skill
-- file itself, and puts 'johnwCritique' to its critic. Both rows are in
-- "Workflows.Prose.Polish". No other row splices this module.
--
-- == What the @it-voice@ compression dropped, and why
--
-- @it-voice\/SKILL.md@ is a page and a half of bullets. House rule 5 (@README@)
-- is that a rubric over roughly sixty lines is a program input and not a define,
-- so this is the operative slice: what the diction must do, what the sentences
-- must do, what the stance must do, and the list of things that must not appear.
-- Three sections are __not__ carried and each is a decision rather than an
-- omission:
--
--   * the @## Examples in register@ block (five flat\/in-register pairs) — it is
--     an illustration of the rules above it and costs a third of the prompt to
--     repeat;
--   * @## Grounding and citation@ — it is about /sourcing/, and a register
--     rubric that also adjudicated evidence would be two rules in one define;
--   * @## Structural conventions@ — it is about a /manual's/ chapter shape, and
--     no caller is writing a manual.
--
-- == The @johnw@ split, now written
--
-- @doc\/design.md@ §7.4 row 16 is one of the seven reworks: @skills\/johnw@ is
-- \"two things fused — a generation rubric and a critique function\", and the
-- level-up is to split them, because the model that wrote the draft is a bad
-- judge of whether it opened with a forbidden opening. That split stayed a name
-- until a row called it; @prose-johnw@ is that row, so the two halves are here.
--
-- The skill is 487 lines with two references (622 in all), so it is __not__ a
-- define: @prose-johnw@ takes it as an @--input-file@ (house rule 5), and the
-- two defines below are each within the sixty-line budget.
--
--   * 'johnwGenerate' is the compact drafting rubric — the five things the
--     skill says to remember, its openings, sentence-level style, tone and
--     endings — and it is what a run given no skill file drafts under, saying
--     so. A run given the file drafts under the file.
--   * 'johnwCritique' is the skill's @## SELF-REVIEW CHECKLIST@, all fourteen
--     items, and its NEVER lists — openings, endings, the banned words and the
--     banned sentence starters of @references\/vocabulary.md@ — as the brief of
--     a party that did not write the draft. Of those lists, the line openings a
--     prefix test can decide are also 'Workflows.Deciders.johnwSlop', which
--     reads the settled draft for nothing.
--
-- Not carried by either: the skill's quoted examples (they illustrate the rules
-- and would double the define), @references\/structure.md@ (the Org-mode post
-- header and section conventions — a property of a finished post, which the
-- operator can add to the @voice@ input), and the personal-corpus background
-- paragraph.
--
-- Nothing in @~\/src\/nix\/config\/ai@ is modified by this module.
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QuasiQuotes #-}

module Workflows.Rubrics.Voice
  ( -- * The institutional register
    itVoice,

    -- * The owner's own voice
    johnwGenerate,
    johnwCritique,
  )
where

import Agentic.Workflow (wft)
import Data.Text (Text)

-- | The elevated, sedate, institutionally grounded register.
--
-- /Source:/ @skills\/it-voice\/SKILL.md@ — @## Register and diction@,
-- @## Sentence architecture and rhythm@, @## Rhetorical stance and tone@ and
-- @## Avoid@, compressed to the constraints an answer can be held to. The
-- header says what was dropped.
itVoice :: Text
itVoice =
  [wft|
  Write in an elevated, sedate, institutionally grounded register: measured,
  authoritative and formal, never casual and never promotional. The voice is
  instructional yet impersonal, grounded yet unhurried. It never sells, never
  hectors, and never raises its voice for grave material.

  Diction. Sustain one formal register throughout, and use no contractions at
  all -- write cannot, do not, need not, it is -- including inside
  instructions. Where two phrasings exist, choose the more formal one provided
  it is exact. State standing norms and the behaviour of systems as plain
  facts in the present indicative, so that a requirement reads as settled
  practice; give procedures in the bare imperative; soften recommendations
  with evaluative framings such as "does well to" or "warrants emphasis"; and
  reserve must and is to for firm obligations, letting the stated stake rather
  than the modal carry the weight. Instruct impersonally: almost never address
  the reader as "you", make roles and systems the grammatical subjects, and
  reserve direct address for the rare passage that turns on the reader's own
  judgment. Embrace technical terms and gloss each at first use. Carry logic
  with elevated connectives -- It follows that, Yet, At the same time, Rather
  than -- in place of plain so, but, also.

  Sentences. Vary length deliberately and widely: build through an occasional
  long sentence that stacks its clauses, then discharge it with a short plain
  declarative that lands one fact. Never settle into uniform length. Join a
  set of parallel provisions with semicolons inside one sentence, closing the
  series with "and" before the last member. Use the colon as a hinge from the
  general to the specific. Give em dashes defined work -- paired for an
  appositive, single and trailing for an illustration or a qualifying turn --
  and never as an all-purpose connective. Open a meaningful share of sentences
  with a fronted subordinate clause, so the governing circumstance is set
  before the main clause resolves it. Give every paragraph a thesis-first
  topic sentence, and close it on a shorter, weighted sentence that draws the
  consequence.

  Stance. Convey importance by naming the concrete consequence, never by
  intensifiers, urgency or exclamation. State risks and limitations in
  measured terms: name the condition, then a flat verdict. Bind each directive
  to the reasoning that justifies it, in the same sentence or the next. Stay
  non-promotional: state every trade-off as plainly, and in the same neutral
  register, as the benefit beside it. Address the reader as a capable steward.
  Resolve a line of reasoning into a compact, understated maxim rather than a
  flourish.

  Do not use: marketing verbs or superlatives -- leverage, empower, unlock,
  seamless, powerful, robust, best-in-class; any contraction; a promise of
  durability or future-proofing; an over-promise of ease, speed or
  completeness; a throat-clearing opener; a decorative triad; the inflating
  antithesis "not just X, it is Y"; anonymous authority such as "studies show"
  or "experts agree"; an exclamation point; a figurative flourish the argument
  has not earned; or condescension of any kind.|]

-- | The owner's voice, as a drafting rubric.
--
-- /Source:/ @skills\/johnw\/SKILL.md@ — @## THE CORE VOICE@ and its five
-- things to remember, @## OPENINGS@, @## SENTENCE-LEVEL STYLE@,
-- @## INTRODUCING TECHNICAL CONCEPTS@, @## CODE PRESENTATION@,
-- @## TONE AND PERSONALITY@ and @## ENDINGS@, compressed to the rules a draft
-- can follow. The header says what was dropped; the bans are 'johnwCritique''s.
johnwGenerate :: Text
johnwGenerate =
  [wft|
  Write like a programmer talking to a friend at a whiteboard: genuinely
  excited about what he is sharing, honest when things are hard, trusting the
  reader to follow, never talking down and never hyping. Five things above all:
  start from personal experience, not from the topic in the abstract; use
  contractions, always (I've, it's, don't, here's, that's) -- except where the
  emphasis falls on the verb; be honest about difficulty and confusion; show
  enthusiasm without hype; and end with insight, not summary.

  Openings. Anchor the piece in a personal situation -- what he was doing, what
  problem he faced, what he discovered -- or an honest confession that this was
  hard to get his head around, or the motivation and backstory. The reader meets
  the human before the topic.

  Sentences. Mix long sentences that pack in detail with short ones that land.
  Let a parenthetical aside carry a real-time thought where one occurs, without
  forcing it. Use double hyphens (--) for an inserted clause, never em dashes.
  Use questions to move between ideas when they arise from the argument -- never
  as hooks. Emphasis is Org-mode: /italic/ for key concepts, =monospace= for
  code, *bold* sparingly.

  Concepts. Build from the simplest possible example up. Show what a thing does
  first, then the principle. Use an analogy to something familiar, and develop
  one analogy thoroughly rather than three quickly. Say what you are not
  covering. For code: say what you are about to show and why, show it, then
  explain what just happened; show evaluated results as `=> result`.

  Tone. State strong opinions directly; where there is uncertainty, say "I
  don't know". Humour is dry, brief and never the point. Lead with your
  position, then support it; give the concrete case before the principle.

  Endings. Close on a reflective insight, a look forward, a quiet line, or a
  practical send-off. End when you are done: if the content is short, let the
  piece be short.|]

-- | The owner's voice, as a critique: the skill's own self-review, put to
-- somebody who did not write the draft.
--
-- /Source:/ @skills\/johnw\/SKILL.md@'s @## SELF-REVIEW CHECKLIST@ (all
-- fourteen items, in order), its two @NEVER@ lists (openings and endings), and
-- @references\/vocabulary.md@'s @## Words and phrases to NEVER use@ and
-- @## Sentence starters to NEVER use@, whole.
johnwCritique :: Text
johnwCritique =
  [wft|
  You are reviewing a draft written to read as if John Wiegley wrote it
  himself. You did not write it. Judge the voice and nothing else -- not
  whether the argument is right. Hold it to his own self-review checklist:

  1. Does the opening start from personal experience or motivation?
  2. Are contractions used throughout? "do not", "does not", "it is", "I am",
     "I have", "that is", "here is", "there is" should be contracted, unless
     the emphasis falls on the verb.
  3. Is there at least one moment of honest difficulty or uncertainty?
  4. Are code examples introduced with context and explained after?
  5. Does the text build from simple to complex?
  6. Are there any of the banned words below?
  7. Are there formulaic transitions ("Additionally", "Furthermore", etc.)?
  8. Does the ending avoid summary and offer insight or a natural close?
  9. Read aloud, does it sound like someone talking, or like a textbook?
  10. Is there any sentence he would be embarrassed to say to a friend?
  11. Are opinions stated directly, not hedged?
  12. Are there "rule of three" constructions (X, Y, and Z) that feel
      formulaic rather than natural?
  13. Are there em dashes? He uses double hyphens or restructures.
  14. Is there a paragraph that could be cut without losing content?

  Never as an opening: "In this article, we will explore...", "Let's dive
  into...", "X is a powerful/robust/essential tool for...", "In today's
  fast-paced world of software development...", "Whether you're a beginner or
  an expert...", a rhetorical "Have you ever wondered how...?", a definition,
  or a statistic for shock value.

  Never as an ending: "In conclusion...", "To summarize what we've
  learned...", "I hope this article has helped you understand...", "Happy
  coding!", a summary list of key takeaways, "Now go forth and...", "The
  future is bright for...".

  Banned words: delve, landscape (abstract), robust, leverage (as a verb),
  ecosystem (unless technically precise), streamline, seamless, empower,
  harness, unlock (figurative), game-changer, paradigm shift, cutting-edge,
  state-of-the-art, best-in-class, holistic, synergy, deep dive, key
  takeaways, elevate, foster or cultivate (abstract), nuanced (as praise),
  tapestry, at the end of the day, it's worth noting that, it bears
  mentioning, importantly (as an opener), notably, crucially, essentially,
  fundamentally, ultimately (as filler), serves as / stands as / acts as.

  Banned sentence starters: Additionally, Furthermore, Moreover, It's
  important to note that, It's worth mentioning that, In today's, When it
  comes to, In terms of, That said, That being said, With that in mind, To
  that end, Moving on, Let's explore, Let's take a closer look at.

  Object with each failure quoted, naming the checklist item or list it
  breaks. Approve a draft that passes them all: a plain draft in his voice is
  a success, and a draft you would have written differently is not a failure.|]
