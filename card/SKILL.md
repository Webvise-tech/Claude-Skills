---
name: Card (Card Tables)
description: >
  Create or override VCP-Pro Card Tables / Card Classes — classify an inserted card (by track pattern,
  property, or fields) and set per-card behavior: which transactions are allowed (MENU_ITEM), PIN
  options, host PIN check, card properties. .ccdef sources → CardTables.rc ([CARDTAB\CARD]). Use for
  bank-specific card tables (BIN ranges) in NDC/DDC projects. Branches into Parameter/Property/NDC.
  General / reusable.
---

# Card (Card Tables)

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules: never edit the original VCP base — override
> into the project's custom feature (`feature_qt_base` here; your project's own custom feature
> elsewhere); never touch, generate, run, or apply any `.rc`; edit only the source (`.ccdef`);
> `src-gen/` is generated output, off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Goal** — one of:
   - **(A) Add/override card tables** for the bank's cards (the common case — bank-specific BIN ranges).
   - **(B) Change a card class's behavior** (menu items, PIN options, host PIN check, properties).
   - **(C) Add a parameter/field/template** used by card classes.
2. **The bank's card list** — for each card type: **name** (e.g. "Mastercard"), **BIN/PAN pattern**
   (e.g. `54*` on Track 2), and the behavior: **PIN_OPTIONS** (min,max,autoproceed e.g. `4,6,0`), which
   **transactions** are allowed (`MENU_ITEM`), host PIN check, admin card, etc.
3. **Classification method per card** — **Track + Pattern**, a **Classification Property** (e.g.
   `CCTAFW_PROP_ACTIVE_IDCU_TYPE` for contactless), or **Classification Fields**. Plus any **Validation
   Fields**.
4. **Reuse?** Which product card tables to reuse (Admin, Contactless, the Default).
5. **FIT import?** Is there a `WINCOR.TXT` (NDC/DDC FIT) to import instead of hand-building?
6. **Dependencies (branches)** — a needed **parameter** → [Parameter skill](../parameter/SKILL.md); a
   classification/card **property** → [Property skill](../property/SKILL.md); the **CARDTABLEGROUP**
   consumer-group used by the host opcode → [NDC skill](../ndc-transaction-opcode/SKILL.md).
7. **Target feature** + project prefix.

> After the answers are in, run the matching workflow. **Card tables are order-sensitive** (first match
> wins) — get the ordering right.

## 1. What this skill covers

The **Card tool** configures **Card Classes (Card Tables)** — it **classifies the inserted card** and
applies per-card behavior. The **Card Validation Framework (CCTAFW)** processes the card tables
**top-to-bottom**; the **first table that matches** (classification + validation) wins and stops the
search. A card class controls: which **transactions/menu items** are enabled (`MENU_ITEM`), **PIN
options/flags**, **host PIN check**, **admin card**, and **card properties** (runtime props set on
match, e.g. transaction chaining).

- **Used only for NDC/DDC projects** (for other host protocols card validation moved to the host) —
  which is exactly this project.
- Source: **`.ccdef`** files. Generated: **`CardTables.rc`** → registry **`[CARDTAB\CARD\<class>]`**.

> ⚠️ Worked examples cite this project's `feature_qt_base` files **as illustration only**. A new
> project has only the **default VCP base** (with sample tables: Admin, Contactless, Default).

## 2. The `.ccdef` source files (the 5 editor pages)

| Editor page | File | Holds |
|---|---|---|
| **General** | the feature `.ccdef` | CCTAFW settings: `settings { configuration_section "CARDTAB"  base_section "CARD" }` (usually defaults). |
| **Card Classes** | `feature_<X>.ccdef` | the **card classes** — default + standard, classification, validation, parameter specs, card properties. *(the main page)* |
| **Parameters** | `parameter.ccdef` | the **available card parameters** (name + allowed values), e.g. `name "ENABLE_HOST_PIN_CHECK" { values {"0","1"} extended }`. |
| **Fields** | `fields.ccdef` | **field / PAN definitions** (track/offset/length), usually referencing a Template (e.g. `CH_BANKCODE` from `T3_PAN_BANKCODE`). |
| **Templates** | `templates.ccdef` | ISO 7813 (Track 1/2) / ISO 4909 (Track 3) **field templates** — *product-only*, not editable in extended features. |

Fields/templates/parameters defined in product `feature_base` are available to all features.

## 3. Card classes / tables

**Card class definition** (`feature_<X>.ccdef`) shape:
```
card classes {
  default class "DEFAULT CARD TABLE 1" {
    description "ON US"
    <classification>
    parameters {
      parameter "VCP-Pro.PIN_FLAG"   = "3"
      parameter "VCP-Pro.MENU_ITEM"  = "BAL;COUT;PINCHG;..."   // enabled transactions (FSCs)
      parameter "VCP-Pro.ENABLE_HOST_PIN_CHECK" = "1"
    }
  }
}
```
- **Default class** (`DEFAULT CARD TABLE <n>`) vs **standard class** (`CARD TABLE <n>`). A standard
  class **inherits** classification/validation/parameter specs from a chosen **default** class
  (one level only). Default classes aren't processed directly — they're inherited and sit at top.
- **Processing order = match priority** (Up/Down). First matching table wins. (Don't reorder FIT
  imports.)

**Classification — how a card is matched to a class** (pick one mechanism):
- **Track + Pattern** — Track 1/2/3 + a pattern where a digit matches literally, **`?`** = any single
  digit, **`*`** = wildcard to end. e.g. Mastercard = Track 2, pattern `54*`; Admin = `????????9999999999`.
- **Classification Property** — check a runtime property, e.g. `CCTAFW_PROP_ACTIVE_IDCU_TYPE = "3"`
  (contactless). *(Pattern and property are mutually exclusive.)*
- **Classification Fields** — check a card field (e.g. chip Service Code).

**Validation Fields** (run after classification) — check a Field with Operator + Check value (+ Alias
to unify differently-defined fields under one runtime name, e.g. `CH_ACCOUNT`).

**Key parameters:** `MENU_ITEM` (the `;`-separated list of enabled transactions / function selection
codes — this is what ties a card to which **Flows** it can run), `PIN_OPTIONS` (e.g. `4,6,0` =
min,max,autoproceed), `PIN_FLAG`, `ENABLE_HOST_PIN_CHECK`, `ADMIN_CARD` (`"0"`=no),
`DYNAMIC_FIT_BLACK_LIST`, `FEE_ACTIVATION`. Set via **Parameter Specifications** (one per class; `…`
multi-select for `MENU_ITEM`/`FEE_ACTIVATION`).

**Card Properties** (per class) — Property + value set when the card matches → `[CARDTAB\CARD\<class>\PROPERTIES]`.

## 4. Project layout & generation

```
Card_PROJECT/                                  (one per ROLE, not per profile)
  src/<custom-feature>/feature_<feature>.ccdef   ← SOURCE card classes
  src/<custom-feature>/parameter.ccdef           ← SOURCE parameters (if extended)
  src-gen/<feature>/CardTables.rc                ← GENERATED, off-limits
```
Generated entries: `"CARDTAB\CARD\<class>" "<parameter>" "<value>"` and
`"CARDTAB\CARD\<class>\PROPERTIES" "<property>" "<value>"`; a `"CARDTAB\CARD" "" "" "-dk"` line resets
the old section. Registry: `[CARDTAB\CARD]`. **You author only the `.ccdef`; never run/apply the rc.**

## 5. Workflows

### 5A. Override / create the card tables (the common case)
1. RMB `feature_base.ccdef` → **Copy file(s) to feature for override** → choose your feature
   (`feature_qt_base`). *Without* a product-feature dependency = faster, inherits the product setup;
   *with* dependency = only when the change depends on your feature being installed. (Or **New → Card
   Class Definition File** from scratch — empty but inheriting product Parameters/Fields/Templates.)
2. On the **Card Classes** page, **Add** card tables for the bank's cards. For each: set **Description**
   (e.g. "Mastercard"), **Track**, **Pattern** (e.g. `54*`), and the **Default** class to inherit from
   (e.g. `DEFAULT CARD TABLE 1`).
3. Set **Parameter Specifications** — e.g. `PIN_OPTIONS = 4,6,0`, `MENU_ITEM = …`. (RMB class → **New
   Child → Parameter Specifications**, then `+` to add a parameter; value from the combo.) Reuse/remove
   Validation Fields as needed.
4. **Order** the tables correctly (Up/Down) — first match wins.
5. Save → generates `CardTables.rc`.

### 5B. Add a parameter/field/template
Define the parameter on the **Parameters** page (`parameter.ccdef`: `name "X" { values {…} extended }`),
or a field on **Fields** (referencing a Template). Then use it in a class's Parameter Specification.

### 5C. FIT import (NDC/DDC)
Import `WINCOR.TXT` (in `support.zip`) → one card class per FIT entry + one Default Card Class per FIT
Switch Index (each `MENU_ITEM = ALL`, to be adjusted manually). Don't reorder afterward.

## 6. Branches

```
Card
 ├─ needs a parameter (value spec)        → [Parameter skill](../parameter/SKILL.md)
 ├─ classification/card property          → [Property skill](../property/SKILL.md)
 └─ CARDTABLEGROUP / consumer-group level → [NDC skill](../ndc-transaction-opcode/SKILL.md)
```
**Link to NDC:** the opcode keyword **`CARDTABLEGROUP`** and the property
`QT_DEFAULT_CARD_TABLE_CONSUMER_GROUP_LEVEL` group card tables by consumer level, feeding the host
opcode. **Link to Flow:** a card class's `MENU_ITEM` decides which transactions (FSCs) the card can run.

## 7. Validation checklist

- [ ] Working only in the custom feature; product `.ccdef` untouched (override / new file instead).
- [ ] Card tables in the **correct processing order** (first match wins); classification (track+pattern
      / property / field) is right and pattern uses `?`/`*` correctly.
- [ ] `MENU_ITEM` lists the intended transactions; `PIN_OPTIONS`/PIN flags set; parameters exist in
      `parameter.ccdef` (branched to Parameter); classification/card properties exist (branched to
      Property).
- [ ] Standard classes inherit from a valid default class (one level).
- [ ] No validation errors; did **not** edit/generate/run/apply any `.rc`; touched nothing in `src-gen/`.

## 8. Source-file template (copy and adapt)

**Card class definition (`feature_<feature>.ccdef`):**
```
package "VCP-Pro" {
  FEATURE
  settings { configuration_section "CARDTAB"  base_section "CARD" }
  card classes {
    default class "DEFAULT CARD TABLE 1" {
      description "ON US"
      parameters {
        parameter "VCP-Pro.PIN_FLAG" = "3"
        parameter "VCP-Pro.MENU_ITEM" = "BAL;COUT;PINCHG;..."
        parameter "VCP-Pro.ENABLE_HOST_PIN_CHECK" = "1"
      }
    }
    class "CARD TABLE 4" {                      // standard class, inherits a default
      description "Mastercard"
      // classification: Track 2, Pattern "54*"
      parameters { parameter "VCP-Pro.PIN_OPTIONS" = "4,6,0" }
    }
  }
}
ToolingVersion { modelVersion "1.00"  toolVersion "3.2.2.3" }
```
**Parameter definition (`parameter.ccdef`):**
```
package "VCP-Pro" {
  PARAMETERS
  parameters { name "ENABLE_HOST_PIN_CHECK" { description ""  values { "0" , "1" }  extended } }
}
```

## 9. Reusing this skill in a NEW project

A new project has only the **default VCP base** (sample tables: Admin, Contactless, Default).
1. Substitute the feature name + project **prefix**; override `feature_base.ccdef` into your feature.
2. Add the bank's card tables (BIN patterns, PIN options, menu items), reusing the default class.
3. `.ccdef` structure, `CARDTAB\CARD` generation, ordering rules, and override behavior are identical.

Runtime needs: `Readme.md` (rules) + this skill + companions it branches into (Parameter, Property,
NDC). No General Documentation travels.
