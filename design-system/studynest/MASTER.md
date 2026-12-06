# Design System Master File — StudyNest

> **LOGIC:** When building a specific screen, first check `design-system/studynest/pages/[page-name].md`.
> If that file exists, its rules **override** this Master file.
> If not, strictly follow the rules below.

---

**Project:** StudyNest
**Generated:** 2026-12-06 (Revised via `frontend-design` two-pass review)
**Category:** Adaptive Study Companion (Educational App — Flutter: iOS, Android, Web)
**Design Dials:** Variance 5/10 (Balanced / Modern) | Motion 3/10 (Subtle) | Density 5/10 (Standard)
**Reference Feeling:** Tarsi (Bryl Lim) — slick and clean, not too much or too little; every element justifies itself.

---

## Step 2 Review Revisions (From Raw `ui-ux-pro-max` Output)

1. **Product & Pattern:** Raw generator matched *"Pet Tech App"* + *"Scroll-Triggered Storytelling"* (web marketing landing with GSAP ScrollTrigger). Revised to **Adaptive Study Companion (Flutter mobile + web)** with an action-first screen architecture: Welcome (dark Owl hero) and Home (light/dark centered Owl + speech-bubble next-step prompt).
2. **Style & Anti-Template:** Raw generator proposed **Claymorphism** (thick 3–4px borders, double inner/outer shadows, toy-like bubbles) and generic SaaS cards (uniform `12px` radius, `rgba(0,0,0,0.1)` shadows everywhere). Replaced with crisp, quiet, Tarsi-inspired flat surfaces using `1px` hairline borders, hierarchy-tiered radii (`24px` primary CTA pills, `16px` cards/inputs/banner, `12px` chips), and zero decorative drop shadows.
3. **Palette:** Raw generator output `#F97316` orange, `#2563EB` blue, `#FFF7ED` warm cream, and `#9A3412` brown. Replaced with StudyNest's grounded 6-color palette (`#1E293B`, `#0F172A`, `#F8FAFC`, `#F59E0B`, `#10B981`, `#64748B`) with full Light and Dark theme parity.
4. **Typography:** Raw generator proposed `Fredoka / Nunito`. Replaced with **`Inter`** (bundled in `pubspec.yaml` at 400, 500, 600, 700), one cohesive family with tight display tracking, sentence case, and zero template chrome (no ALL-CAPS eyebrows, no `·` meta chains, no `→` button arrows, no single-word headline color accents).
5. **Restraint & Motion:** Replaced web GSAP scroll-reveal snippets with StudyNest's single motion focal point — the **Pixel Owl idle bob + line-change pop** — respecting `MediaQuery.disableAnimationsOf(context)`.
6. **Stack & Copy:** Replaced web-only CSS/checklist items with verified Flutter guidelines (`Theme.of(context)`, `lightTheme` + `darkTheme`, `Semantics`, `AnimationController.dispose()`, `44pt`/`48dp` touch targets) and StudyNest's active-voice copy rules.

---

## Global Rules

### Color Palette

Core 6-color system with semantic light/dark surface and border tokens:

| Role | Hex | Token | Usage |
|------|-----|-------|-------|
| Deep Slate Navy | `#1E293B` | `color.brand.navy` | Primary brand ink, Welcome dark hero backdrop, light-mode headings & primary text, dark-mode card backdrop contrast |
| Midnight Slate | `#0F172A` | `color.surface.darkScaffold` | Dark-mode scaffold background |
| Crisp Mist | `#F8FAFC` | `color.surface.lightScaffold` | Light-mode scaffold background |
| Owl Amber | `#F59E0B` | `color.brand.amber` | Primary CTA fill, active focus ring, streak spark, urgent review accent |
| Mastery Emerald | `#10B981` | `color.brand.emerald` | Mastery progress bars, completed streaks, high-confidence state |
| Slate Steel | `#64748B` | `color.text.lightSecondary` | Secondary labels and supporting descriptions on light surfaces |

#### Semantic Theme Mapping (Light & Dark)

| Semantic Token | Light Mode | Dark Mode | Contrast / Usage Notes |
|----------------|------------|-----------|------------------------|
| `background` | `#F8FAFC` | `#0F172A` | Scaffold canvas (`AppColors.backgroundLight` / `primaryDark`) |
| `surface` | `#FFFFFF` | `#26364F` | Primary cards and inputs |
| `surfaceMuted` | `#F1F5F9` | `#334155` | Subtle pills, input wells, secondary chips |
| `bannerSurface` | `#E2E8F0` | `#26364F` | Home Owl speech-bubble container |
| `textPrimary` | `#1E293B` | `#FFFFFF` | >= 13:1 contrast against scaffold |
| `textSecondary` | `#64748B` | `#CBD5E1` | >= 4.5:1 contrast for body and supporting text |
| `onAmber` | `#1E293B` | `#1E293B` | Always pair dark navy ink on `#F59E0B` amber buttons (never white on amber) |
| `border` | `#E2E8F0` | `#334155` | `1px` structural border on cards and inputs |
| `accentHover` / `amberDark` | `#D97706` | `#D97706` | Pressed state or dark amber text accent on `#FFFBEB` |
| `amberTint` | `#FFFBEB` | `#33291A` | Subtle selected-answer or highlight fill |
| `emeraldTint` | `#ECFDF5` | `#0F2E26` | Mastery badge fill (pair with `#1E293B` or `#065F46` text on light, `#FFFFFF` on dark) |
| `error` | `#EF4444` | `#EF4444` | Validation errors and missed-answer indicator (`#FEF2F2` light tint) |

**Contrast Rule:** Never use `#10B981` emerald for small body copy on `#FFFFFF` (contrast ~2.5:1). Use `#10B981` for progress fills, indicator dots/bars paired with text, or large bold metrics; keep readable body labels in `textPrimary` / `textSecondary`.

---

### Typography

- **Primary & Only Family:** `Inter` (`assets/fonts/Inter-{Regular,Medium,SemiBold,Bold}.ttf`)
- **Role:** Single cohesive sans-serif across display, UI labels, and body copy; use `tabular-nums` (`FontFeature.tabularFigures()`) on countdowns, streak counts, and mastery percentages.
- **Line Measure:** Keep readable body and Owl speech copy under 65–75 characters per line (constrain wide web/tablet viewports to `maxWidth: 640px` for focused study views).

| Role | Size | Weight | Line Height | Tracking | Usage |
|------|------|--------|-------------|----------|-------|
| `display` | `28sp` | `700` (Bold) | `1.2` (`34sp`) | `-0.02em` | Welcome hero headline |
| `title` | `20sp` | `700` (Bold) | `1.3` (`26sp`) | `-0.01em` | Screen AppBar & primary prompt heading |
| `section` | `16sp` | `600` (SemiBold) | `1.35` (`22sp`) | `0` | Card titles & Owl speech line |
| `body` | `15sp` | `400` (Regular) | `1.5` (`22.5sp`) | `0` | Primary reading copy & quiz stems |
| `label` | `15sp` | `700` (Bold) | `1.2` (`18sp`) | `0` | Primary CTA button text |
| `caption` | `13sp` | `500` (Medium) | `1.4` (`18sp`) | `0` | Helper text, due counts, secondary metadata |

**Typographic Discipline (Anti-Template Rules):**
- Always use **sentence case** — no tracked-out ALL-CAPS eyebrows above headings.
- Never highlight a single word inside a headline with a different color or italic style.
- Never join metadata with middle dots (`A · B · C`) or `WORD — fragment` labels; give distinct values clean spacing or separate lines.
- Never append `→` to button or link copy.

---

### Spacing, Layout & Sizing

*Density: 5/10 — Standard (4/8dp rhythm)*

| Token | Value | Usage |
|-------|-------|-------|
| `space.xs` | `4px` | Tight inline icon-to-label nudge |
| `space.sm` | `8px` | Minimum gap between adjacent touch targets; compact chip padding |
| `space.md` | `16px` | Standard internal card padding & vertical item gap |
| `space.lg` | `24px` | **Standard horizontal page gutter (`24px`)** & section spacing |
| `space.xl` | `32px` | Major section separation |
| `space.2xl` | `48px` | Top/bottom breathing room around Owl hero |
| `space.3xl` | `64px` | Generous Welcome hero vertical framing |

**Layout Concept:**
Every screen is built around **one primary decision** framed by `24px` horizontal gutters and generous vertical breathing room:
- **Welcome:** Centered dark-mode focal column (`#1E293B` / `#0F172A`) anchoring the framed `200px` Pixel Owl hero above one clear promise and one primary amber CTA.
- **Home:** Centered Owl + speech-bubble banner at the top, followed by left-aligned, scannable next-step cards (`1px` border, zero heavy shadows) telling the student what to study next.

**Alignment Guidance:**
- **Center-align** only the Welcome hero and the Home Owl + speech-bubble banner.
- **Left-align** all study cards, task lists, quiz choices, forms, and error/empty-state guidance for fast between-class scanning.

**Touch & Control Geometry:**
- **Primary Button Min Height:** `52px` (`Size.fromHeight(52)`), radius `24px`, elevation `0`.
- **Minimum Touch Target:** `44pt × 44pt` (iOS) / `48dp × 48dp` (Android), with at least `8px` gap between adjacent interactive controls.
- **Hierarchy-Tiered Radii:** `24px` (Primary/Secondary CTA pills), `16px` (Cards, inputs, Owl banner), `12px` (Topic chips, badges, inline alerts).
- **Elevation & Borders:** `0` drop shadow on default cards and buttons; define boundaries with `1px` borders (`#E2E8F0` light / `#334155` dark). Reserve subtle elevation only for transient overlays/modals.

---

## Motion & The One Bold Element

**The ONE Bold Element:** The **Pixel Owl mascot and its speech-bubble banner** (`200px` framed hero on Welcome; centered Owl + speech bubble on Home).
- **Allowed Motion (`3/10 Subtle`):** Owl idle bob and a crisp pop on speech-bubble line change, plus quiet `150–200ms` state transitions (`easeOut`) for button press and progress bar fills.
- **Forbidden Motion:** No staggered page-load slide-ups on cards, no hover bounce/scale on static containers, no parallax or scroll-scrubbing.
- **Reduced Motion:** Check `MediaQuery.disableAnimationsOf(context)`; when true, freeze the Owl idle bob and apply instant state swaps. Always `dispose()` every `AnimationController`.

---

## Voice & Copy Rules

StudyNest's copy sounds like a sharp, encouraging study buddy — never corporate, never cutesy-bloated:
- **Plain verbs, sentence case, active voice:** Say what happens on tap (`"Take the diagnostic"`, `"Start 5-min review"`, `"Review weak topic"` — never `"Submit"` or `"Get Started"`).
- **Action consistency:** Keep the same verb across trigger and confirmation (`"Save plan"` → `"Plan saved"`).
- **Errors explain the fix:** Never apologize or stay vague (`"Couldn't sync your review. Check your connection and tap Retry."`).
- **Empty states invite action:** (`"Nothing due right now. Practice your weakest topic or add study notes."`).
- **One job per line:** Keep Owl speech lines short enough to read in one glance between classes.

---

## Flutter Implementation & Pre-Delivery Checklist

Grounded in `ui-ux-pro-max` Flutter stack (`theme`, `animation`, `accessibility`) and UX (`touch target`, `reduced motion`) queries:

- [ ] **Theme access:** Read all colors and text styles via `Theme.of(context)` / `ThemeContext` extension — never hardcode per-screen hex values.
- [ ] **Light & Dark parity:** Verify contrast (`>= 4.5:1` normal text, `>= 3:1` UI/icons) in both `AppTheme.lightTheme` and `AppTheme.darkTheme`.
- [ ] **Semantics:** Wrap custom tappables and meaningful Owl/status icons in `Semantics(label: ...)` and exclude purely decorative graphics (`ExcludeSemantics`).
- [ ] **Touch & Safe Areas:** `>= 52px` primary buttons, `>= 44pt`/`48dp` interactive hit areas, `>= 8px` target gaps, and `SafeArea` on headers/bottom CTAs.
- [ ] **Lifecycle & Motion:** Dispose all `AnimationController`s; honor `MediaQuery.disableAnimationsOf(context)`.
- [ ] **Screen Readers & Viewport:** Test VoiceOver/TalkBack traversal order and verify 375px phone, tablet, and Flutter Web (centered `maxWidth: 640px` study column, visible keyboard focus).
