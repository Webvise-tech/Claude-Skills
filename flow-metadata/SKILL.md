---
name: Flow Metadata
description: >
  Define/override the Flow Actions catalog (.fmd) — the Actions a flow element may use and each
  Action's Return Codes + descriptions, that the Flow tool reads to populate and validate flows.
  Use when a Flow step needs an Action or RC that isn't in the catalog. Companion to Flow — the Flow
  skill branches into this one. Generates NO output (referenced by the Flow generator). General /
  reusable.
---

# Flow Metadata

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules: never edit the original VCP base — define
> Actions only in your **own custom feature's** `.fmd` (a Project Developer cannot edit product
> Actions); edit only the source (`.fmd`). Flow Metadata generates **no** `.rc` (it's consumed by the
> Flow generator), so there's nothing to run/apply.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Why is this needed?** Usually the **[Flow skill](../flow/SKILL.md) branched here** because a step's
   **Action** or a needed **Return Code** isn't in the catalog. Capture the exact Action + RCs the flow
   needs.
2. **Does the Action already exist in the framework (code)?** **Critical:** an Action is implemented in
   the VCP-Pro framework (code). This tool only describes the Action's **metadata** so the Flow tool
   knows about it — **it does not create the Action's behavior.** If the Action isn't code-backed, this
   won't make it work — flag that to the user.
3. **Flow type** — **Transactional (TaFW)**, **SOP**, or **Host Protocol**. The `.fmd` must be the same
   type as the flow that uses it.
4. **The Action spec** — `name` (unique, no spaces), **brief** + **full** description, **Cancel
   Supported** (Yes/No/NOT SET), **Parameter Format** (regex the parameter must match), and the
   **Return Codes** (value + description, e.g. `0=Ok`, `1=Error`, `18=Fatal`).
5. **Target feature** + project prefix (your own feature — not a product one).

> After the answers are in, add the Action to your feature's `.fmd`, then return to the Flow skill.

## 1. What this skill covers

**Flow Metadata (`.fmd`)** is the **catalog of Actions** the Flow tool offers. For each Action it
defines the **name**, descriptions, cancel support, parameter format, and the **Return Codes (RCs)** an
element using that Action will return. When you build a flow, the Action dropdown and the RCs you wire
come **from here**.

- One **Flow Metadata project per workspace per type** (Transactional / SOP / Host Protocol) — **not**
  tied to a profile. Source: **`.fmd`**. **No generated output** (the Flow generator reads it).

> ⚠️ Worked example cites this project's `feature_qt_base` `.fmd` **as illustration only**. A new project
> has only the **default VCP base** Actions.

## 2. How the Flow tool uses the metadata (reachability + last-wins)

- A `.fmd` is **reachable** by a flow if the selected **profile contains its feature** AND both belong
  to projects of the **same type** (HP / TaFW / SOP).
- A flow element can use **only** Actions from reachable `.fmd` files.
- If two files describe **competing** behavior for the same Action, the Flow tool uses the one found
  **last in the feature installation order** (same last-wins rule as everywhere).

So: a flow's available Actions/RCs = the union of reachable `.fmd` Actions, resolved by install order.

## 3. The `.fmd` structure & Action attributes

```
component <feature> {                 // e.g. feature_qt_base
  description : "<feature description>"
  functions [
    function (
      name       : <ACTION_NAME>      // unique, NO spaces
      usage      : "<full description>"
      briefUsage : "<brief description>"
      rcmap [
        rc "0"  for "Ok"
        rc "1"  for "Error"
        rc "18" for "Internal/Syntax error"
      ]
    )
  ]
}
ToolingVersion { modelVersion "1.00"  toolVersion "3.2.2.3" }
```

**Action attributes** (Flow Metadata editor):
- **Name** — unique, no spaces; identifies the Action.
- **Brief / Full Description** — shown in the Flow tool + Flow documentation.
- **Cancel Supported** — `Yes` / `No` / **`NOT SET`** (third state when not yet specified; matters for
  AUTOCANCEL Complex Gateways).
- **Parameter Format** — a **regex** the element's `parameter` must match (validated in the flow).
- **Return Codes specification** — the list of RCs; each = **value** (numeric) + **Description / "Dedicated
  to"**. RC values must be **unique** within the Action.
- **Abstract Action Behavior** (`NONE`/`RELEVANT`/`SWITCH`/`HOST_COMMUNICATION`), **Abstract Action
  Label**, and **Abstract Flow Happy Path** on an RC — these are **Product-Developer-only** (Abstract
  Flow); a Project Developer leaves them as-is.

## 4. Workflow — add an Action (or RC)

1. Ensure a Flow Metadata project exists for the **flow type** (one per type per workspace).
2. In your **own feature's** `.fmd` (create one in the feature folder if needed), right-click the
   feature node → **create Action**.
3. Set **Name** (no spaces), **brief**/**full** description, **Cancel Supported**, **Parameter Format**
   (regex), and **add the Return Codes** (value + description; values unique). Saving with errors is
   blocked.
4. **Return to the Flow skill** — the Action and its RCs are now selectable on flow elements.

> Adding only an RC to an existing Action you own = add it in that Action's `rcmap`. (You cannot edit a
> *product* Action's metadata as a Project Developer.)

## 5. Who branches into this skill

```
Flow  ──(step needs an Action/RC not in the catalog)──►  Flow Metadata  (add it)  ──►  return to Flow
```
This skill is the catalog the **[Flow skill](../flow/SKILL.md)** consults; it has no branches of its
own (but remember: the Action's *behavior* lives in framework code, not here).

## 6. Validation checklist

- [ ] Defining Actions only in your **own feature's** `.fmd` (not a product feature).
- [ ] The `.fmd` is the **same type** (HP/TaFW/SOP) as the flow that uses it, and its feature is in the
      profile (reachable).
- [ ] Action **Name** unique + no spaces; **RC values unique**; descriptions present; Parameter Format
      regex valid.
- [ ] Confirmed the Action is **code-backed** in the framework (metadata alone doesn't implement it).
- [ ] No validation errors (saving is blocked otherwise). Nothing to run/apply (no generated output).

## 7. Source-file template (copy and adapt)

```
component <custom_feature> {
  description : "<feature description>"
  functions [
    function (
      name       : <ACTION_NAME>
      usage      : "<full description of what the action does>"
      briefUsage : "<short description>"
      rcmap [
        rc "0" for "Ok"
        rc "1" for "Error"
      ]
    )
  ]
}
ToolingVersion { modelVersion "1.00"  toolVersion "3.2.2.3" }
```

## 8. Reusing this skill in a NEW project

A new project has only the **default VCP base** Actions.
1. Substitute the feature name + project **prefix**; one Flow Metadata project per flow type.
2. Define your own feature's Actions/RCs in your `.fmd` (and ensure the framework implements them).
3. Reachability/last-wins rules and the grammar are identical.

Runtime needs: `Readme.md` (rules) + this skill + the [Flow skill](../flow/SKILL.md) it serves. No
General Documentation travels.
