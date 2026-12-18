---
name: writing
description: Specific, honest prose for readers other than the user, in any language. Use when writing or rewriting text that someone else will read — documents, emails, announcements, release notes, PR descriptions, READMEs, help articles, onboarding, app store or marketing copy, notifications and UI text longer than a label — or when the user asks to make a text sound less generic or less "AI". Not for code, code comments or chat replies to the user.
argument-hint: "review"
---

# Writing

Write text that could only have been written for this reader and this subject.
Generic prose comes from writing without a brief: with no direction, the model
falls back on the average text for that genre. This skill forces the brief, keeps
the facts exact and removes the defaults by name.

## Ground rules

- **The brief wins.** A voice, wording or format the user or project pins down is
  followed exactly, even if it appears in [TELLS.md](TELLS.md).
- **Exact text stays exact.** Names, quotes, figures and any wording the user gave
  are kept verbatim.
- **Facts are never invented.** No made-up figures, dates, prices, quotes,
  testimonials, sources or "studies show". Missing material is a labeled slot
  (`[price]`, `[launch date]`), listed at the end of the reply.
- **Nothing the brief did not ask for.** No slogans, taglines, closing questions or
  extra sections the reader does not need.

## Workflow

### 1. Brief

Before writing, settle these five lines (infer them; ask only when a wrong guess
would waste the text):

```text
Reader: who reads it, what they already know, where (inbox, phone, docs site)
Purpose: what the reader should know or do after reading
Facts: the exact facts the text may use, and nothing else
Voice: a named, concrete register (see below)
Format: channel, length limit, structure (plain paragraphs unless the reader scans)
```

**Voice** is named, not described with adjectives. "Professional", "friendly" or
"engaging" describe nothing a reader can see. Name a real register instead: "a
release note an admin skims in 20 seconds", "a letter from the owner of a small
shop", "a field manual", "a newspaper brief", "a support reply from a senior
engineer". If the project has a voice document (`docs/voice.md` or a section of
`docs/design.md`), it is the voice.

### 2. Write

- Lead with the point: the first sentence carries what the reader most needs.
- One idea per paragraph; short sentences; concrete nouns, real numbers, named
  things. Replace every abstraction with the example it stands for.
- Use the reader's words, not the product's internal ones.
- Stop when the purpose is met. No recap, no closing offer.

### 3. Review against the tells

Check the draft against [TELLS.md](TELLS.md), in the text's language. A tell is
rewritten, not softened: replace it with the concrete thing it was standing in for,
or delete the sentence. Then two tests:

- **Neighbor test**: could this sentence appear unchanged in a text about another
  product or event? If yes, make it specific or cut it.
- **Read-aloud test**: would a person say it this way to this reader? If not,
  rewrite it the way they would.

### 4. Variants

When asked for several versions, write each one from the brief, not from the
previous draft, so the wording and structure of one do not leak into the next.
Change one decision per variant (voice, lead, length) and say which.

## `review`

When invoked with `review` or asked to review a text: list each tell found with its
line and the rewrite, plus any invented or unsupported fact, before editing. Do not
edit until the user says which to apply, unless they asked for the fix directly.

## Sources

Ideas credited, wording original: the beailabs guide "Guía de estilos y
generación de carteles" (2026; name what you want, remove defaults by name, exact
text "and no other text", fresh context per variant), and Anthropic's
`frontend-design` UX-writing notes (Apache-2.0).
