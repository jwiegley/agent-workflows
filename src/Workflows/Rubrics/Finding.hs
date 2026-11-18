-- |
-- Module      : Workflows.Rubrics.Finding
-- Description : The finding schema, once. Eleven copies ended here.
--
-- __Provenance.__ @~\/src\/nix\/config\/ai\/agents\/*-reviewer.md@, the
-- @## Output format@ section. Eleven agent files carried this block; nine were
-- byte-identical, and the differences in the rest are recorded below as
-- /variants of one value/ rather than as eleven independent texts.
--
-- __Every source named in this module is retired, and the schema is kept on
-- purpose.__ The eleven @agents\/*-reviewer.md@ files were deleted from the
-- corpus in nix @983877a2@ (2026-11-13) and @commands\/deep-review.md@ in
-- @b8979411@ (2026-10-29); none has a successor file. What this module holds is
-- therefore a frozen copy, and it stays the house finding format because the
-- current corpus still asks for the same thing: @skills\/heavy-review\/SKILL.md@
-- has every pass return \"finding, file and line, evidence, severity, source
-- pass\", ranked critical, high, medium or low, and
-- @skills\/wiggum\/resources\/reviews.md@ (Triage) ranks every finding on that
-- four-step scale. The haddocks below keep naming the retired files because
-- they are where each line was read.
--
-- The corpus had already drifted once here, and that is the whole argument for
-- this module: @commands\/deep-review.md@ consumed these findings and printed a
-- category vocabulary of its own with __two entries no agent file carried__ —
-- @Simplification@ and @Dead Code@ — so a reviewer emitting the agent
-- vocabulary and a coordinator collating the deep-review one disagreed about
-- what a category /is/, and nothing in Markdown could notice. Here the vocabulary
-- is a Haskell list, the schema is derived from it, and adding a category
-- reaches every brief by being added.
--
-- The drift is __resolved in favour of the consumer__, and this is the one place
-- that decision is made: the two extra categories are real (a pass hunting for
-- code that need not exist and an @eliminate-dead-code@ pass produce nothing
-- else), and a producer that
-- cannot name what it found is a producer whose findings get filed under
-- @Style@.
--
-- Nothing in @~\/src\/nix\/config\/ai@ is modified by this module or by
-- anything in this tree. The corpus was read as data.
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QuasiQuotes #-}

module Workflows.Rubrics.Finding
  ( -- * The vocabulary
    severities,
    categories,

    -- * The schema
    findingSchema,
    findingSchemaWith,

    -- * The three documented variants
    soundnessLine,
    confidenceFloor,
    verdictSpec,
    flagSpec,
  )
where

import Agentic.Workflow (wft)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prose (tshow)

-- | @Severity levels: CRITICAL, HIGH, MEDIUM, LOW.@
--
-- /Source (retired):/ every @agents\/*-reviewer.md@, the closing line of
-- @## Output format@. Ordered worst-first, which is the order a report is
-- sorted in, and the scale @skills\/heavy-review\/SKILL.md@ still ranks by.
severities :: [Text]
severities = ["CRITICAL", "HIGH", "MEDIUM", "LOW"]

-- | The @**Category**@ vocabulary, reconciled.
--
-- /Source (retired):/ the eight that the eleven @agents\/*-reviewer.md@ files
-- agreed on, plus the two @commands\/deep-review.md@'s collator printed and no
-- producer emitted. Ten rows, in one list, rather than eight in eleven briefs
-- and ten in one collator.
categories :: [Text]
categories =
  [ "Bug",
    "Security",
    "Performance",
    "Simplification",
    "Dead Code",
    "Style",
    "Convention",
    "Edge Case",
    "Documentation",
    "Test Coverage"
  ]

-- | The schema every reviewing question ends with.
--
-- /Source (retired):/ @agents\/haskell-reviewer.md@ and ten siblings, verbatim
-- but for the category line, which is derived from 'categories' so that the
-- copies could not drift.
findingSchema :: Text
findingSchema = findingSchemaWith []

-- | 'findingSchema' with extra lines appended to the block — the variants the
-- corpus carried, supplied by the caller rather than forked into a second copy
-- of the schema.
--
-- /Sources of the variants (retired):/ @agents\/cpp-reviewer.md@ and
-- @agents\/typescript-reviewer.md@ added a soundness line;
-- @agents\/security-reviewer.md@ and @agents\/perf-reviewer.md@ were quoted in
-- the review commands with a confidence floor. Each is one argument here, not
-- one file there.
findingSchemaWith :: [Text] -> Text
findingSchemaWith extras =
  [wft|
  If the invoking prompt specifies a findings format, use that. Otherwise,
  produce each finding in this default structure:

  ### [SEVERITY] Short title
  - **File**: path/to/file.ext#L<start>-L<end>
  - **Category**: {categoryLine}
  - **Confidence**: <0-100>
  - **Problem**: <1-2 sentence description>
  - **Impact**: <why this matters>
  - **Fix**: <concrete suggestion, ideally with code>
  {extraLines}
  Severity levels: {severityLine}. Every finding must include a file path,
  line range, severity, confidence score, and a concrete fix suggestion.|]
  where
    categoryLine = T.intercalate " | " categories
    severityLine = T.intercalate ", " severities
    extraLines
      | null extras = ""
      | otherwise = T.intercalate "\n" extras <> "\n"

-- | The extra line @cpp-reviewer@ and @typescript-reviewer@ carry.
--
-- /Source (retired):/ the two files' @## Output format@ sections, which were
-- the eleven's only textual divergence that said something.
soundnessLine :: Text
soundnessLine =
  "- **Soundness**: <what makes this certain, or what would settle it>"

-- | The confidence floor a cross-cutting pass is held to.
--
-- /Source (retired):/ the review commands quoted a floor for the security and
-- performance passes; the number is the caller's and the sentence is one. No
-- row calls this today.
confidenceFloor :: Int -> Text
confidenceFloor n =
  [wft|
  Report only findings whose Confidence is {floorText} or higher. A finding
  you cannot reach that number on is a verification action, not a finding:
  say what you would have to check.|]
  where
    floorText = tshow n :: Text

-- | The line a question whose answer is a __verdict__ ends with.
--
-- /Source:/ @example-000@'s own @verdictSpec@, which is the shape
-- 'Agentic.Workflow.panel' folds. It is here rather than beside a program
-- because every panel in this tree ends with it and a panel whose members
-- disagree about how to say no is a panel that settles by accident.
verdictSpec :: Text
verdictSpec =
  "Reply with exactly APPROVE if acceptable, or OBJECTION: <one line> if not."

-- | The line a question whose answer is a __flag__ ends with.
flagSpec :: Text
flagSpec = "Reply with exactly yes or no."
