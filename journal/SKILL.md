---
name: Journal (Electronic Journal)
description: >
  Create/override Journal messages and Journal types — the audit/protocol log a self-service app writes
  for every transaction, error, device and operator event. Source `.journal` (messages, keyed by numeric
  Journal ID) + `.jourtype` (types: path/destination/maxFiles) → JournalTypes.rc + Journal<TYPE>.rc
  ([JOURNAL\TOPMSG]/[…\ERRMSG] registry). A flow writes one via the BAS_WRITE_JOURNAL action with the
  Journal ID as parameter; the message text pulls live values from Data Dictionary Properties. General /
  reusable. Branch in when a flow/event needs to record something, or to change an existing log line.
---

# Journal (Electronic Journal)

> **What it is:** the **Journal** tool handles all journaling for a self-service app — it records
> activities (consumer transactions, operator sessions, device/application status, errors) to one or
> more destinations (**file, printer, monitor/ProAgent, event, database**). Think of it as the ATM's
> **audit trail / protocol log**, used for dispute resolution, troubleshooting and operations — *not*
> the customer receipt (that's [Form](../form/SKILL.md), though a journal type **can** print).
>
> Same **HANDS-OFF** rules as every tool: you author **source** (`.journal` / `.jourtype`); the
> generated **`.rc`** is off-limits ([README §3](../vcp-start/SKILL.md)). Override into **`feature_qt_base`**,
> never edit the base (`Journal_PROJECT_PRJBASE`).

## 0. Intake — ask before creating/changing a journal

1. **New Journal ID, or override an existing one?**
   - *Override* a product/base Journal ID (change its text, type or destination) → use the
     "Override journal-id in other feature" path into `feature_qt_base`.
   - *New* message → pick a free **numeric Journal ID inside this project's declared `ranges`**
     (e.g. the base uses `300000–319999` "Project specific"). Ask which range/number to use.
2. **What event triggers the write, and from where?** A **Flow step** (`BAS_WRITE_JOURNAL` action,
   Journal ID as the step parameter), framework code, or StepLoader? If it's a flow, we'll add the
   action in the [Flow skill](../flow/SKILL.md).
3. **What must be recorded?** The fixed text **plus** which live values — each runtime value is a
   **Data Dictionary Property** (`%PROP_NAME%`); if a needed property doesn't exist, branch to the
   [Property skill](../property/SKILL.md). Also: any multi-string args the caller passes (`#1#`, `#2#`).
4. **Which journal type(s)?** `TOP` (technical/dev detail), `ERR` (high-level errors), `CUST` (customer),
   or a custom type (e.g. `CUSTOM`). One Journal ID can have a different `TextToken` per type.
5. **Destination & retention** (only if defining/changing a *type*): which device(s) — file / printer /
   monitor / … — `maxFiles`, `path`, `codePage`, encryption?
6. **Localized?** Journal text is generally operational (often one language); if it must follow a
   language, branch to [Text](../text/SKILL.md). Don't assume — ask.

> Never invent a Journal ID, a property name, or a destination — get them from the user or the project.

## 1. The two source files

| File | What it defines | Generates |
|---|---|---|
| **`.journal`** | the **messages** — each a numeric **Journal ID** with its text, per journal type | `Journal<TYPE>.rc` → `[JOURNAL\TOPMSG]`, `[JOURNAL\ERRMSG]`, … registry |
| **`.jourtype`** | the **journal types** — `path`, `defaultDevice` (destination), `maxFiles`, `codePage`, `[encrypted]`, `[linkedTo]` | `JournalTypes.rc` → `[…\JOURNAL]` type config |

Live base example: `Journal_PROJECT_PRJBASE/src/feature_customizing/feature_customizing.{journal,jourtype}`.

## 2. `.jourtype` — a journal type (destination of the log)

```
package "feature_qt_base" journalTypes {
    journalType "CUSTOM" {
        path "%PROTOPAS_ROOT%\\Journals\\CUSTOM"   // physical folder (env var allowed)
        defaultDevice 1                            // destination bit-field (see below)
        maxFiles 10                                // rotate: keep N daily files
        codePage 1                                 // encoding
        extension                                  // (optional flags)
    }
}
```
Pre-configured types: **TOP** (Technical Oriented Protocol — dev detail), **ERR** (error log), **CUST**.
A new file is created each **day** (filename = date stamp); `maxFiles` caps disk usage.

**`defaultDevice` = a destination bit-field (values are ADDED):**

| Bit/value | Destination |
|---|---|
| `0` | none |
| `1` | journal **file** |
| `2` | journal **printer** |
| `3`* | old journal **event** (`CCJOURNAL_EVT_DATA_AVAILABLE`) — *note the base `.journal` header numbers bits 1/2/3/6; the framework also exposes monitor/DB/eventlog destinations. Confirm the exact bit for your target.* |
| `6`* | new journal **event / monitor** (`CCJOURNAL_EVT_DATA_MONITOR`, ProAgent/TM) |

> e.g. destination **`3`** = file (1) **+** printer (2). Use the value the project/host expects — ask if
> unsure; a wrong destination silently sends the log nowhere useful.

## 3. `.journal` — a journal message (Journal ID + text)

```
encoding= "UTF-8" Feature "feature_qt_base" {
    context "Journal" textDescriptions {
        JournalText {
            textID "300000" alias "CUSTOM view was shown or not" description "" textList {
                TextToken {
                    text "@005  @001 Custom View shown: #1##NL#" journalType "CUSTOM"
                },
                TextToken {
                    text "800001;#1#" journalType "RCC" journalMapping {
                        externalID "CB_JOURNAL_EXTENSION_WITH_DATA"
                        value "(.*);(.*),#ID#:String:RegExp:1,VALUE:String:RegExp:2"
                    }
                }
            }
            sampleData { value "YES" }
        }
    }
    ranges {
        Range { from 300000 to 319999 description "Project specific" }
    }
}
```

- **`textID`** = the **Journal ID** (the number a flow/code passes to write this line). Must fall inside a
  declared **`ranges`** block — ranges exist so IDs are never silently redefined across features.
- **`alias` / `description`** = human label (editor only).
- **`textList`** = one **`TextToken`** per **`journalType`** — the *same* Journal ID can render
  differently for TOP vs CUST vs a custom type.
- **`journalMapping`** (optional) = maps the line to an external journal extension with a regex capture
  (advanced — e.g. the `RCC` token above splits `id;value` into named fields). Only needed for external
  journal integration; ask before adding.
- **`sampleData`** = preview value for the editor.

### What goes inside the `text` string

| Syntax | Meaning |
|---|---|
| plain text | fixed text logged verbatim |
| **`@NNN`** | **TOP/special variable** — `@005` = timestamp, `@001` = journal number. (Base messages conventionally start with `@005 @001`.) |
| **`#n#`** | **macro / multi-string arg** — the *n*-th string the caller passes when writing (so one ID can carry runtime args). |
| **`#NL#`** | newline (messages conventionally end with `#NL#`). |
| **`%PROP_NAME%`** | **Data Dictionary Property** resolved at runtime; supports index + format: **`%PROP_NAME[index];formatID%`**. This is how a journal logs live transaction values. |

> The `%…%` properties are the hand-off to the [**Property skill**](../property/SKILL.md): if the value
> you need to log isn't already a property, create it there, then reference it here.

## 4. How a journal gets written (the trigger)

The Journal tool only **defines** the lines; something must **write** them at runtime:

- **From a Flow (the usual path):** add the **`BAS_WRITE_JOURNAL`** action as a flow step, with the
  **Journal ID** as the step parameter (e.g. a step `JournalizeTransactionCount` → `BAS_WRITE_JOURNAL`,
  param `300001`). Do this in the [**Flow skill**](../flow/SKILL.md) — Journal owns the message, Flow
  owns the trigger. If `BAS_WRITE_JOURNAL` isn't in the action catalog, check
  [Flow Metadata](../flow-metadata/SKILL.md).
- **From framework/StepLoader/app code:** built-in transactions and overlays call the Journal framework
  with their own Journal IDs.

## 5. Create / override — procedure

**New Journal ID**
1. Intake §0 → confirm range/number, type(s), destination, properties.
2. In `…_PRJ_SELF/src/feature_qt_base/…`, add a `JournalText` with the chosen `textID`, a `TextToken`
   per `journalType`, and the text (fixed + `@`/`#`/`%…%`). Ensure a `ranges` block covers the ID.
3. If a new **type** or destination is needed, add/adjust the `journalType` in the `.jourtype`.
4. Branch to [Property](../property/SKILL.md) for any missing `%PROP%`; branch to
   [Flow](../flow/SKILL.md) to add `BAS_WRITE_JOURNAL` where the event happens.
5. **Stop at source.** The user generates/applies the `.rc` (`JournalTOP.rc` etc. → `[JOURNAL\TOPMSG]`).

**Override an existing Journal ID** (best practice — never edit the base)
1. Locate the base `JournalText` (the ID you want to change).
2. **Override the journal-id into `feature_qt_base`** (the override is nested under the original
   feature's folder to keep dependency tracking), then edit the overridden `TextToken`'s text /
   journalType / destination.
3. Source only — user applies the `.rc`.

## 6. Where Journal sits vs the other tools

- **≠ Form/receipt** — Form ([Form skill](../form/SKILL.md)) is the customer-facing printed document;
  Journal is the audit/protocol log (though a journal *type* can target the printer). Different files
  (`.flc` vs `.journal`), different purpose.
- **Reads Property, doesn't define it** — values come from the Data Dictionary via `%PROP%`
  ([Property](../property/SKILL.md)).
- **Triggered by Flow** via `BAS_WRITE_JOURNAL` ([Flow](../flow/SKILL.md) / [Flow Metadata](../flow-metadata/SKILL.md)).
- **Editor mirrors the Text tool** — same look/feel as [Text](../text/SKILL.md) (special entries,
  macros, property placeholders) but a different output and a numeric-ID + ranges model.

## 7. Validation checklist

- [ ] Journal ID is **numeric** and falls inside a declared **`ranges`** block (no clash with base IDs).
- [ ] A `TextToken` exists for **every** journal type the message must appear in.
- [ ] Every `%PROP_NAME%` referenced **exists** as a Data Dictionary property (or was created in Property).
- [ ] `@005`/`@001` and trailing `#NL#` follow the project convention; `#n#` args match what the caller passes.
- [ ] If a type/destination was added: `defaultDevice` bit-field, `path`, `maxFiles`, `codePage` set; the
      target device actually exists.
- [ ] Change made by **override into `feature_qt_base`**, base untouched; only **source** edited — no `.rc`.
- [ ] The write is wired: a `BAS_WRITE_JOURNAL` flow step (or code) actually passes this Journal ID.

## 8. Reuse in a NEW project
The `.journal` / `.jourtype` model is generic. For a new project: declare a project **range**, add your
`JournalText` IDs (one `TextToken` per type, properties via `%…%`), define/point at the journal **types**
you need with the right destinations, and wire each write with `BAS_WRITE_JOURNAL` in the flow. Keep all
of it under `feature_qt_base` and let the user apply the `.rc`.
