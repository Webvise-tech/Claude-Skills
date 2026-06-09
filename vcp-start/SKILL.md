---
name: vcp-start
description: >
  START HERE before any VCP-Pro (Diebold Nixdorf ATM) customization task. The governing entry point —
  read first, every time. Defines the non-negotiable golden rules (override into feature_qt_base, never
  edit the product base; never touch/generate/run/apply any .rc), the project-kickoff protocol (on a new
  project: draw the full system architecture to a markdown file + ask for the documentation directory),
  the feature-tree skill orchestration, the intake protocol, and the index of every tool skill (Flow,
  Parameter, Property, Screen, Text, Form, Card, NDC-Transaction OpCode, Flow Metadata, Journal, NDC-SIM,
  CUINFO). Branch from here into the specific tool skill for the task.
---

# README — Read This First, Before Every Task

This is the **entry file**. Read it at the start of **every** task before doing anything else. It defines the non-negotiable rules and how the skills fit together. After reading it, go to the relevant skill (usually **Flow**) and follow the skill tree.

---

## 0. Project kickoff — do this FIRST when a new project starts

> Before any building, set up the project. A project starts **from scratch**, and the **only** things
> you have are:
> - **these Skills** (this README + the `Skills/` tree), and
> - an **empty workspace** — it contains **only the default VCP** layer (the product base). There is
>   **no AMB / no `QT_` / `feature_qt_base` customization yet**, and **no documentation** unless the
>   user gives it to you.
>
> You build the customer project **on top of** that default workspace, overriding into
> `feature_qt_base` (see §1).

When the user gives you a **project description**, do these two things before touching any skill:

1. **Draw the entire system architecture and save it to a markdown file.**
   - Produce a complete picture of the system to be built from the description: the **transactions/flows**,
     the **tools each one touches** (Flow → Property/Parameter/Screen/Text/NDC/Form/Card/Journal…), the
     **host/NDC** side, the **devices** (cassettes/currency), and the **testing** artifacts (NDC-SIM,
     CUINFO) — and how they connect.
   - Save it as a dedicated file in the project (e.g. `ARCHITECTURE.md` or `<project>-architecture.md`).
     This file is the **map** you and the user work from and update as the build proceeds.
   - Use it to identify, up front, **which skills** the project needs and **what intake data** is still
     missing (so you know what to ask for).

2. **Ask the user for the documentation directory.**
   - Request the **path to the documentation directory** so you have access to the General Documentation
     (and Training) for that VCP version while you work.
   - Without it you can still build from the skills, but the documentation lets you **verify formats and
     behavior** instead of relying only on the skill summaries. If the user can't provide it, say so and
     proceed from the skills alone.

Only **after** the architecture file is drawn and the documentation directory is known (or confirmed
unavailable) do you enter the skill tree (§2) and start collecting each skill's intake (§5).

---

## 1. Golden rule: never change the original VCP — always override

- **Never edit the original/base VCP artifacts.** Do not modify anything in the product/default base projects (`*_PROJECT_PRJBASE` / `*_PROJECT_PRJ-BASE`). They are read-only product layer.
- To change behavior, you **override** into the customer feature **`feature_qt_base`** inside the **`*_PROJECT_PRJ_SELF`** layer.
- The override is a **new artifact prefixed `QT_`** that keeps the original name (e.g. base `ST_BAS_Authorization` → override `QT_ST_BAS_Authorization`; new transaction → `QT_FX_<NAME>`). It lives under `…_PRJ_SELF/src/feature_qt_base/…`.
- Callers are repointed to the `QT_` override; untouched logic still delegates to the base flows by reference.

> In short: **don't change the original — copy/override it into the `QT_`-named feature.**

---

## 2. Work as a feature tree (skill orchestration)

Build each feature as a **tree**, traversed like a call stack:

1. Start at the **root skill** for the task (typically **Flow**).
2. Follow its steps. When a step needs something owned by another tool — e.g. the flow needs a **Property** or **Parameter** that doesn't exist yet — **branch into that tool's skill**, create the item there following that skill's own steps, **then return** to where you left off and continue.
3. This is **recursive**: a dependency skill may itself branch into another skill. Always unwind back to the parent and finish it.

Each skill is **self-contained** (owns its own tool's procedure and can be entered directly) but **cross-references** sibling skills at the exact hand-off points instead of duplicating their steps.

```
Flow (root)
 ├─ add element X, Y
 ├─ element Z needs a Property → go to Property skill → create → return
 ├─ element needs a Parameter → go to Parameter skill → create → return
 └─ continue & finish the flow
```

---

## 3. Registry / `.rc` — HANDS OFF

- The **Registry** holds the changes that take effect; they are produced as **`.rc` files** (generated output, found under `src-gen/`).
- The Registry has **two folders**:
  - **current version** — the **fixed, original** registry. It is **never changed**. Treat it as read-only reference.
  - **custom** — the registry that **gets updated when the `.rc` files are run**. This is where applied changes land.
- **You must NEVER:**
  - change a `.rc` file manually,
  - generate / run / apply the `.rc` for the user,
  - touch anything related to the `.rc` / Registry process.
- `.rc` is **generated, read-only, off-limits.** Authoring happens only in the source artifacts (e.g. `.wdw` for flows); the user handles everything `.rc`-related.

---

## 4. Additional rules (derived from the documentation — please confirm)

These are not in the prompt above but follow from how the system works; I'm proposing them as part of these standing rules:

- **`src-gen/` and `docImages/` are generated — do not edit.** `src-gen/*.rc` (covered by §3) and the rendered `docImages/*.png` diagrams are tool output, not source.
- **Edit only source artifacts in `…_PRJ_SELF/src/feature_qt_base/`** — flows are `.wdw`, and other tools have their own source files (parameters, properties, texts, view keys, etc.).
- **Do not modify the documentation.** `General Documentation/` and the `Training/` lessons are training input — read-only.
- **Two knowledge sources per task:** search the **General Documentation** (how it works) *and* the **Training** lessons (how to do it). Some features exist only in documentation, not in training — for those, use documentation only.
- **Work from the overrides only.** The product-base flow sources are not in the workspace; treat base flows referenced by path as black boxes.
- **Naming conventions** (must be followed for every override/new artifact): `FX_` = top-level customer transaction; `ST_` = reusable sub-flow; feature-domain infixes like `BAS_` (base), `EMV_` (EMV); the override keeps the original name and lives under `feature_qt_base`. (Full convention detail lives in each tool's skill.)

---

## 5. Intake protocol — every skill asks before it acts

Each skill MUST begin with an **Intake** step: before creating or changing anything, ask the user the
specific questions that skill needs, and wait for the answers.

- **Never assume or invent inputs.** If the user says "do whatever is needed" but hasn't provided the
  required data, **ask for it** — do not guess.
- Each skill defines its own **required questions** (and which inputs are mandatory vs optional).
- **Optional steps must be confirmed, not assumed.** If part of a skill is not always needed, the
  skill asks whether to do it. (Example: in the NDC skill, a **Mapping** is not always required — the
  skill always asks *whether* a mapping is needed and *what* must be displayed/extracted, and asks for
  the request/response trace when it is.)
- Only after the needed answers are in does the skill proceed down its tree.

## 6. Skill index

> To be filled in as skills are created. Each entry: skill name — what it owns — when to branch into it.

- **[NDC-Transaction OpCode](../ndc-transaction-opcode/SKILL.md)** — implements/overrides a full NDC host-protocol transaction: Function Selection Code (NDC Metadata) + OpCode buffer + Next State return-code map + response Mapping. Branch in when a bank provides a transaction with its opcode(s), next state(s) and a request/response trace.
- **[Parameter](../parameter/SKILL.md)** — create/override/extend registry parameters (`.metadata` base defs + `.parameter` real values/overrides → `.rc`). Branch in when a flow, NDC transaction, or feature needs a config value created or changed (e.g. a new `TRANSACTION\<CODE>`, a device requirement, a receipt option).
- **[Property](../property/SKILL.md)** — create/override runtime properties (`.props` → `DataDict.rc` + StepLoader XML / restart_properties), owned by a Framework via the Data Dictionary. Branch in when a flow gateway/step, an NDC opcode keyword or mapping target, a screen/form/text/journal needs a runtime value that doesn't exist (StepLoader = no-code path).
- **[Flow](../flow/SKILL.md)** — the spine/root: create or override transaction flows (`.wdw` state machine of Activities/DialogActivities/Subprocesses/Gateways/Events connected by RCs → `CCSTPTAB` `.rc`). Branch in to implement/change a transaction's logic; it in turn branches into Property, Parameter, Screen, Text, NDC, Metadata.
- **[Flow Metadata](../flow-metadata/SKILL.md)** — the Actions catalog (`.fmd`): defines the Actions a flow may use + each Action's Return Codes. Companion to Flow — branch in when a flow step needs an Action/RC not in the catalog (note: the Action's behavior must exist in framework code). Generates no output.
- **[Screen (View Key)](../screen-viewkey/SKILL.md)** — create/override the screens shown to the customer: a `.dialog` view key configures an HTML view (`.htmldef` metadata) → per-form-factor `.rc` (touch/softkey) + GUI JSON. Branch in when a Flow DialogActivity needs a screen, or to change buttons/timeouts/displayed data; it branches into Text + Property.
- **[Text](../text/SKILL.md)** — create/override localized texts (Text IDs) for screens (APP), receipts (Printer), DM, and **add/configure languages** (`settings.language`). `.textconfig` → per-language `.rc`. Branch in when a screen/flow/receipt needs a label/message, or to add a new language.
- **[Form (Receipt)](../form/SKILL.md)** — create/override printed receipts/journals: XFS forms (`.form`→`.flc`) and Dynamic Forms (a collection of **nested** sub-forms with conditions/loops → `.rc`). Branch in for a transaction's receipt; it branches into Text/Property/Parameter (often a parameter/text change suffices).
- **[Card (Card Tables)](../card/SKILL.md)** — create/override Card Classes/Tables: classify the inserted card (track pattern / property / fields) and set per-card behavior (`MENU_ITEM`, PIN options, host PIN check, card properties). `.ccdef` → `CardTables.rc` (`[CARDTAB\CARD]`). Branch in for bank-specific card tables (BIN ranges) in NDC/DDC projects.
- **[NDC-SIM (Host Simulator)](../ndc-sim/SKILL.md)** — maintain `ndc-sim.ini`, the NDC host **simulator** for testing on the VM (not from docs; AMB-compatible). Its `:FUNC_TABLE` maps each request OpCode → the Next State/screen/receipt the simulated host replies. **Sync rule:** every opcode/next-state created in the NDC project must get a matching `:FUNC_TABLE` line. (A test artifact — edited directly, not subject to the `.rc` rules.)
- **[CUINFO (test cassettes)](../cuinfo/SKILL.md)** — maintain `CUINFO.dat`, the simulated ATM Cash Unit Info (cassette inventory: currency, denomination, note counts, type, position) for testing dispense on the VM (not from docs). Keep in sync with the cassette Parameters and NDC-SIM `:CASSETTES`. (Test artifact — edited directly.)
- **[Journal (Electronic Journal)](../journal/SKILL.md)** — create/override Journal messages (`.journal`, keyed by numeric Journal ID) and Journal types (`.jourtype`: path/destination/maxFiles) → `JournalTypes.rc` + `Journal<TYPE>.rc` (`[JOURNAL\TOPMSG]`…). The app's audit/protocol log (TOP/ERR/CUST). Branch in when a flow/event must record something; a flow writes one via the `BAS_WRITE_JOURNAL` action, and the text pulls live values from Data Dictionary Properties (`%PROP%`).
- _Runtime Data_ — (pending)

