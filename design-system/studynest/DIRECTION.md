# StudyNest — Design Direction Sheet (Phase 1)

**Status:** Pending approval before Phase 2 implementation
**Stack:** Flutter (iOS, Android, Web) | **Dials:** Variance `5/10`, Motion `3/10`, Density `5/10`
**Visual Reference:** Tarsi (Bryl Lim) — crisp, restrained, zero-clutter UI where every element earns its space.

---

## 1. Core Palette (6 Named Hex Values)

| Name | Hex | Role |
|------|-----|------|
| **Deep Slate Navy** | `#1E293B` | Brand ink, Welcome dark backdrop, light-mode headings & button text on Amber |
| **Midnight Slate** | `#0F172A` | Dark-mode scaffold canvas |
| **Crisp Mist** | `#F8FAFC` | Light-mode scaffold canvas |
| **Owl Amber** | `#F59E0B` | Primary CTA fill, active focus border, streak highlight |
| **Mastery Emerald** | `#10B981` | Mastery bars, completed reviews, positive streak state (never small body text on white) |
| **Slate Steel** | `#64748B` | Secondary descriptions & metadata (`#CBD5E1` in dark mode) |

Surfaces stay flat and quiet (`#FFFFFF` / `#26364F` dark) separated by `1px` borders (`#E2E8F0` / `#334155` dark) instead of drop shadows.

---

## 2. Typeface & Roles

- **Single Family:** `Inter` (Regular `400`, Medium `500`, SemiBold `600`, Bold `700`).
- **Hierarchy:** `display` `28sp/700` (Welcome); `title` `20sp/700` (Screen headers); `section` `16sp/600` (Card titles & Owl line); `body` `15sp/400` (`1.5` line height); `label` `15sp/700` (CTAs); `caption` `13sp/500` (Due counts & hints).
- **Rules:** Sentence case everywhere; `tabular-nums` on timers, streaks, and percentages; max ~65–75 chars per line; no ALL-CAPS eyebrows, no `·` meta chains, no `→` button arrows, no single-word headline color highlights.

---

## 3. Spacing Scale & Geometry

- **4/8dp Rhythm:** `4px` (`xs`), `8px` (`sm`, min target gap), `16px` (`md`, card padding), `24px` (`lg`, **page side padding**), `32px` (`xl`), `48px` (`2xl`), `64px` (`3xl`).
- **Controls:** `52px` minimum primary button height (`24px` radius), `44pt` iOS / `48dp` Android minimum touch targets, `16px` card/input radius, `12px` chip radius, `640px` max content width on tablet/web.

---

## 4. Layout Concept & Alignment

**One-sentence concept:** An adaptive, single-decision study flow where the Pixel Owl frames what to do next and quiet, hairline-bordered cards get the student into a review in one tap.

```text
WELCOME (dark, side-by-side)         HOME (light/dark, Owl centered + cards left)
┌─────────────────────────┐          ┌─────────────────────────┐
│                         │          │ StudyNest        [mode] │
│ StudyNest   ┌─────────┐ │          │       ( Owl )           │
│ Study       │         │ │          │ ┌─────────────────────┐ │
│ smart,      │ 216+px  │ │          │ │ "2 reviews due."    │ │
│ not hard.   │   Owl   │ │          │ └─────────────────────┘ │
│             └─────────┘ │          │ ┌─────────────────────┐ │
│ ┌─────────────────────┐ │          │ │ Next: Bio Ch. 4     │ │
│ │  "Ready for check?" │ │          │ │ [ Start 5-min quiz ]│ │
│ └─────────────────────┘ │          │ └─────────────────────┘ │
│ [    Create account    ]│          │                         │
│ [  Continue as guest   ]│          │                         │
└─────────────────────────┘          └─────────────────────────┘
```

- **Center-aligned:** Welcome hero and Home Owl + speech-bubble banner.
- **Left-aligned:** All study cards, topic rows, quiz options, and forms.

---

## 5. The ONE Bold Element

**Spend boldness in one place:** the **Pixel Owl mascot and its speech-bubble banner** (including its subtle idle bob and line-change pop, disabled under reduced motion). Everything around it—cards, progress rows, inputs, navigation—stays flat, quiet, and predictable so the student never fights visual noise between classes.

---

## 6. Principles & Voice

1. **Decide for the student:** Surface the single highest-value next action (weakest topic, due review, streak saver) before secondary navigation.
2. **Earn every pixel:** No decorative shadows, gradient washes, ALL-CAPS eyebrows, or redundant card chrome.
3. **One playful buddy, calm surroundings:** Let the Owl carry warmth and encouragement while layout, type, and borders stay disciplined.
4. **Action-naming copy:** Plain verbs, sentence case, active voice (`"Start 5-min review"`, `"Take the diagnostic"`). Errors explain the fix; empty states invite the next study move.
5. **Accessible by default:** High contrast in both themes (`#1E293B` on `#F59E0B`), `Semantics` labels, `44pt/48dp` targets, and `MediaQuery.disableAnimationsOf(context)` support.
