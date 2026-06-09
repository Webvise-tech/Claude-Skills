---
name: Property
description: >
  Create or override VCP-Pro Properties — runtime variables managed by the Data Dictionary and owned
  by a Framework, defined in .props and generated to DataDict.rc (+ StepLoader XML / restart_properties).
  Use when a flow, an NDC opcode keyword or mapping target, a screen, a form, text, or journal needs a
  runtime value that doesn't exist yet. Companion skill — other skills branch into this one.
  General / reusable.
---

# Property

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules apply: never edit the original VCP base —
> override/create in the project's custom feature (`QT_`/`feature_qt_base` here; your project's own
> custom feature elsewhere); never touch, generate, run, or apply any `.rc`/`.xml`; edit only the
> source (`.props`); the `src-gen/` folder is generated output, off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Property name** — convention `<OWNER/PRJ>_PROP_<NAME>` (uppercase, underscores). For this
   project's custom props the prefix is the project's (e.g. `QT_…`). Confirm the name.
2. **What does it hold / why** — a one-line purpose (becomes the mandatory `brief` description).
3. **Owner Framework** — which framework stores/provides it (e.g. `feature_base.CCTransactionFW`,
   `feature_base.CCDataFW`). Default to `CCTransactionFW` via StepLoader unless told otherwise.
4. **Data type** — `string` (default & required for StepLoader) / `bool` / `char` / `short` / `long` /
   `ushort` / `ulong` / `uchar` / `binary`.
5. **How will the value be supplied?** This picks the property kind:
   - **StepLoader** (no code — the default for project developers): ask `setSupported`,
     `returnNotSet`, `initStep` (NO/APPLICATION/SESSION/TRANSACTION).
   - **Normal** (needs a real framework with getter/setter in code) — only if a developer owns it.
   - **DataFW / "is parameter"** (the value lives in / links to a registry parameter).
   - **Combined** (sum/subtract of other properties), **Alias** (points to another property/index),
     **Array** (indexed).
6. **Restart-resistant?** (survive reboot) → add `dump`.
7. **Default value**, and for arrays the index range.
8. **Target project context** — the custom feature + project prefix.
9. **Branched in from another skill?** Capture the exact name/type/owner the caller (Flow / NDC) needs,
   create it, and return.

> After the answers are in, author the `.props` definition (§7).

## 1. What this skill covers (and Property vs Parameter)

A **Property** is a **runtime variable** ("RuntimeData") read and possibly changed **during** a
transaction. It is managed by the **Data Dictionary Framework** and **owned by a Framework** (a
ProTopas module). The Data Dictionary does **not** store the value — it only knows each property's
**type** and **owner**, and routes the **getter/setter** to that owner. *You cannot create a property
unless a framework handles it* — which is why **StepLoader** (a no-code overlay framework) is the
usual path.

> **Property ≠ Parameter.** A **Parameter** is a *static* value stored in the Windows registry
> (install-time config). A **Property** is a *runtime* value managed by the Data Dictionary, often
> *seeded from* a parameter (`is parameter`) but changing during the transaction. (Parameter →
> [Parameter skill](../parameter/SKILL.md).)

This skill is a **companion** that other skills branch into:
- **NDC-Transaction OpCode** — an opcode keyword of type `PROPERTY`, or a **mapping** target property,
  doesn't exist → create it here, return. (e.g. `QT_HOST_TRANSACTION_PHASE`, `QT_BALANCE_ACCOUNT_NB`.)
- **Flow** — an Exclusive Gateway check or a step parameter reads a property that's missing → here.

> ⚠️ Worked examples cite this project's `QT_` / `feature_qt_base` files **as illustration only** — they
> do not ship. A new project has only the **default VCP base**; create your own in your own feature.

## 2. The property model

The source `.props` file (a **text** file with strict syntax — no form editor; use `Ctrl+Space`
IntelliSense; the `frameworks` section must come before `properties`):

```
package "<pkg>" {                         // e.g. "qt_AMB"; product uses "VCP-Pro"
  feature "<feature>" {                    // same feature the file lives in
    fileNames { … }                        // optional: output rc names (only if >1 props file/feature)
    frameworks {                           // OPTIONAL — define a framework's getter/setter ids ONCE
      framework "CCTransactionFW" { provide { getter for string with id 16  setter for string with id 17 } }
    }
    properties {
      property "<NAME>" { owner "<feature>.<Framework>"  type <type>
        description { brief "<mandatory>" full "<optional>" }
        default "<value>"
        steploader { setSupported TRUE  returnNotSet TRUE  initStep TRANSACTION }   // if StepLoader
      }
    }
  }
}
ToolingVersion { modelVersion "1.02"  toolVersion "3.2.2.3" }
```

- **owner** = the Framework that handles the property. Product frameworks are already defined; you only
  add a `frameworks{…}` block when introducing a new framework.
- **default** is *informational* for a Normal property (the framework's code decides the real default);
  for a StepLoader property it **is** applied as the initial value and reset per `initStep`.

## 3. Project layout & generated outputs

```
Properties_PROJECT_<PROFILE>_SELF/
  src/<custom-feature>/<name>.props                         ← SOURCE (you edit this)
  src-gen/<custom-feature>/DataDict.rc                      ← GENERATED: [DATADICT\PROPERTIES\<NAME>]
  src-gen/<custom-feature>/restart_properties.rc            ← GENERATED (dump props): [TRANSACTION\GENERAL\RESTART_PROPERTIES]
  src-gen/<custom-feature>/StepLoaderFiles/PROPERTY_<NAME>.xml ← GENERATED (StepLoader props)
```
`DataDict.rc` registers each property's `DATA_TYPE` + `OWNER_FW` under `[DATADICT\PROPERTIES\<NAME>]`.
The StepLoader `PROPERTY_<NAME>.xml` carries the runtime config (DATA_TYPE, OWNER_FW, CHARSET,
SEND_EVENT, ARRAY_SIZE, SET_SUPPORTED, RETURN_NOT_SET, INIT_STEP, INIT_VALUE). **All of `src-gen/` is
off-limits — author only the `.props`. You never run/apply the rc or copy the xml; the user does.**

## 4. Golden rules

- Never edit product `.props` directly — create/override in your custom feature. (Double-clicking a
  product `.props` opens the *project* version; to *view* the product definition use **Open specific
  version → Product Role / BASE**.)
- **Default to a StepLoader property** for anything a project developer creates — it needs **no code**.
  A **Normal** property requires a real framework with getter/setter implemented in (Java) code; only
  use it when a developer owns that framework.
- Naming: `<OWNER/PRJ>_PROP_<NAME>`, uppercase + underscores, name unique. (Viewstate properties for
  buttons use `VAR_<CMDID>_VIEWSTATE_S` / `VAR_DEVICES_<DEVICE>_VIEWSTATE_S`.)

## 5. Property types

**General (Data-Dictionary) types:**
- **Simple / Normal** — a standard property the owner framework stores and exposes via getter/setter.
  Requires framework code.
- **Combined** — value = `+`/`-` of other numeric properties (`combine "PROP_A" + "PROP_B"`). No owner
  needed.
- **Dump (Restart)** — value stored in CMOS on set, **survives reboot** (`dump` keyword). Lands in
  `[TRANSACTION\GENERAL\RESTART_PROPERTIES]`. *All dump properties must be ready at startup or the app
  won't start.* Arrays can dump specific indices (`dump { indices [0..5] }`).

**Special types:**
- **StepLoader** — **no-code** property via the StepLoader overlay framework: add a `steploader{…}`
  block → Tooling generates `PROPERTY_<NAME>.xml`. **`string` type only.** Keys:
  - `setSupported` TRUE/FALSE — allow the setter (else read-only).
  - `returnNotSet` TRUE/FALSE — if TRUE, an empty value returns **NOT_SET (-4)** instead of `""`
    (matters for `CHECK_DATA` / Flow Exclusive Gateway, where NOT_SET ≠ empty).
  - `initStep` — when the default is reset: `NO` (never) / `APPLICATION` (app restart) / `SESSION`
    (session end) / `TRANSACTION` (transaction end).
  - **Prerequisite:** the StepLoader definition must be present in the Repository Manager registry
    section (set up already in many features; not always).
- **Array (Indexed)** — `array [ index [0..29] description{…} default … ]`; per-index/range
  descriptions; combinable with StepLoader (non-zero index defaults aren't used for StepLoader → NOT
  SET).
- **DataFW** — owner `CCDataFW`; **links a property to the registry / a parameter** via
  `alias is parameter "PATH\IN\REGISTRY"`. This is the **property↔parameter bridge**: setting the
  property writes the registry value. (Registry path prefixes: `\\` absolute, `\` under WN, `.\` under
  ProTopas\CurrentVersion, no prefix under CCOPEN.) Don't use for sensitive data.
- **Alias** — points to another property (often a specific array index):
  `alias "feature_base.CCTAFW_PROP_CUSTOMER_INPUT_VARIABLE" [73]`. Setting the alias sets the original.
  Cannot be a dump property.

## 6. Data types
`binary`, `bool`, `char`, `long`, `short`, `string`, `uchar`, `ulong`, `ushort`. **StepLoader supports
`string` only** (fine in practice — the Data Dictionary converts string↔number).

## 7. Workflow — create a new property (StepLoader, the common case)

1. Ensure a custom `.props` exists in your feature (`Properties_PROJECT_<PROFILE>_SELF/src/<feature>/`).
   Create one if needed (`package "<pkg>" { feature "<feature>" { properties { } } }`).
2. Add the `property "<NAME>"` with **owner**, **type string**, mandatory **description.brief**, and
   **default**.
3. Add a **`steploader`** block (`setSupported`, `returnNotSet`, `initStep`) — no code required.
4. *(optional)* Add **`dump`** to make it restart-resistant.
5. Save → generates `DataDict.rc` (+ `PROPERTY_<NAME>.xml`, + `restart_properties.rc` if dump). **You
   stop here** — you do not run the rc or copy the xml.

> ✅ *Illustrative (this project):* `feature_qt_base.props` defines `QT_BALANCE_ACCOUNT_NB`,
> `QT_HOST_TRANSACTION_PHASE`, `QT_DEFAULT_CARD_TABLE_CONSUMER_GROUP_LEVEL`, `QT_NEXT_STATE`,
> `QT_NEXT_STATE_REASON` — all `owner "feature_base.CCTransactionFW"`, `type string`, with
> `steploader{ setSupported TRUE returnNotSet TRUE initStep TRANSACTION|SESSION }`. These are exactly
> the properties the NDC OpCode/Mapping branch into this skill to create.

## 8. Override / scope

- Properties follow the same scope model: you cannot modify product scope; changes are made in your
  project feature. **Open specific version** views a parent/product definition (read-only).
- Inherited/override and **Restore from parent** behave as in the other tools.
- A property name must be unique across the resolved set.

## 9. Who branches into this skill

Properties are consumed widely — any of these may need a property created here first:
- **Flow** — Exclusive Gateway checks and step parameters.
- **NDC OpCode** — `PROPERTY` keywords; **NDC Mapping** — extraction targets.
- **Form** — receipt values, conditions, loops. **Journal** — values to journalize.
- **Screen** — screen parameter values. **Text** — displayed/conditional values.
- **RuntimeData** — sets simulated property values for Tooling/testing.

## 10. Validation checklist

- [ ] Working only in the custom feature / `_SELF` layer; product `.props` untouched.
- [ ] `brief` description present (mandatory); name unique and follows `<PRJ>_PROP_<NAME>`.
- [ ] StepLoader props are `type string`, have a valid `initStep`, and the StepLoader prerequisite is
      satisfied; `returnNotSet` chosen deliberately (NOT_SET vs empty matters for gateways).
- [ ] Owner framework exists (or a `frameworks{}` block defines a new one once).
- [ ] `dump` only where restart-resistance is truly needed (all dump props must be ready at startup).
- [ ] No validation errors (a model with errors generates no output).
- [ ] You did **not** edit, generate, run, or apply any `.rc`/`.xml`, and touched nothing in `src-gen/`.

## 11. Source-file templates (copy and adapt — no AMB files required)

**StepLoader property (the default no-code path):**
```
package "<pkg>" {
  feature "<custom_feature>" {
    properties {
      property "<PRJ>_PROP_<NAME>" {
        owner "feature_base.CCTransactionFW"
        type string
        description { brief "<what it holds>" }
        default ""
        steploader {
          setSupported TRUE
          returnNotSet TRUE
          initStep TRANSACTION        // NO | APPLICATION | SESSION | TRANSACTION
        }
        // dump                        // add to survive reboot
      }
    }
  }
}
ToolingVersion { modelVersion "1.02"  toolVersion "3.2.2.3" }
```

**DataFW property linked to a registry parameter (property↔parameter bridge):**
```
property "<PRJ>_PROP_<NAME>" {
  owner "feature_base.CCDataFW"
  type string
  alias is parameter "PATH\IN\REGISTRY"
}
```

**Alias to an array index of an existing property:**
```
property "<PRJ>_PROP_<NAME>" {
  owner "feature_base.CCTransactionFW"
  type string
  alias "feature_base.CCTAFW_PROP_CUSTOMER_INPUT_VARIABLE" [73]
}
```

## 12. Reusing this skill in a NEW project

A new project has only the **default VCP base** — the AMB/`QT_` props above don't exist there.
1. Substitute the package, feature, and project **prefix**.
2. Default to **StepLoader** properties (no code). Use Normal only if a developer owns the framework.
3. Generated-output structure (`DataDict.rc`, `PROPERTY_*.xml`, `restart_properties.rc`) and scope
   rules are identical.

Runtime needs: `Readme.md` (rules) + this skill. No General Documentation travels.
