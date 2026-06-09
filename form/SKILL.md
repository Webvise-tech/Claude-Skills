---
name: Form (Receipt)
description: >
  Create or override VCP-Pro printed forms (receipts/journals) — XFS forms (.form → .flc) and Dynamic
  Forms (a collection of nested sub-forms → .rc) printed by the XFS printer service. Supports NESTED
  forms (Referenced SubForm + Dynamic sub-forms with Condition/Loop). Use when a transaction's receipt
  needs creating or changing. Branches into Text/Property/Parameter. General / reusable.
---

# Form (Receipt)

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules: never edit the original VCP base — override
> into the project's custom feature (`QT_`/`feature_qt_base` here; your project's own custom feature
> elsewhere); never touch, generate, run, or apply any `.flc`/`.rc`; edit only the source (`.form`,
> `.media`); `form-gen/` is generated output, off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Goal** — one of:
   - **(A) Change receipt content** — often **not a form edit at all**: header/footer text, options, etc.
     come from **Parameters / Text IDs / Properties**. Ask whether a parameter/text already controls it
     (the Form tool is the exception — many values come from elsewhere; check first).
   - **(B) Override a form** (change a field's position/size/value, add a field).
   - **(C) Create a new form** (an XFS form, or a Dynamic Form that assembles sub-forms).
   - **(D) Nest/condition/loop a sub-form** (add/condition/repeat a sub-form in a Dynamic Form).
2. **Which form** — base name + scope. Note the **page-code suffix** = language (`HEAD06`=English,
   `HEAD04`=Spanish; **no suffix** = Multilanguage form). Is it an **XFS** form or a **Dynamic** form?
3. **What changes** — the field(s): name, **position (x,y in RC/char units)**, **size**, **overflow**,
   and the **value source** (static / Text ID / Property / host print data).
4. **Host vs client receipt?** For pure NDC/DDC the host usually sends the receipt; client receipts are
   assembled from forms. Confirm which the transaction uses.
5. **Dependencies (branches)** —
   - a printed label/text → [Text skill](../text/SKILL.md) (`PRINT_<form>_<field>`)
   - a field value from a property → [Property skill](../property/SKILL.md)
   - a value controlled by a parameter (header/footer/options) → [Parameter skill](../parameter/SKILL.md)
6. **Target project context** — feature + project **prefix**.

> After the answers are in, run the matching workflow. **First ask if a Parameter/Text/Property already
> controls the value** — overriding the form is often unnecessary.

## 1. What this skill covers (the printing concept)

A **Form** holds the **positioning + presentation** of each field of a printed document. The
**application provides only the data** (field name → value); the **XFS printer service** owns the form
and renders it (font/size/position). Forms cover **Receipt / Journal / Passbook / Document / Scanner**.

- Source: **`.form`** (an XMI/Graphiti diagram, like `.wdw`). Generated: **`.flc`** (XFS form, consumed
  by the printer service) **or** **`.rc`** (Dynamic Form). A `.media` defines the physical paper.
- **VCP-Pro receipts are Dynamic Forms** — a **collection of reusable sub-forms** (HEAD, FOOT, EMV,
  CARD_DATA, HOST_PRINT_DATA…) printed in order, with **conditions** and **loops**. That's the nesting.

> ⚠️ Worked examples cite this project's `QT_`/`feature_qt_base` forms **as illustration only**. A new
> project has only the **default VCP base**.

## 2. Two form kinds

| Surface | Generates | What it is |
|---|---|---|
| **XFS Form** | `.flc` | A concrete printed form: a grid (`formSize` in char units) of positioned **fields**. |
| **Dynamic Form** | `.rc` | A VCP-Pro **assembly of sub-forms** (snippets), printed sequentially; supports **conditions** and **loops**. No media. The product's receipt mechanism. |

> The Form tool generates **`.flc` for XFS forms** and **`.rc` only for Dynamic Forms**.

## 3. Project layout & generation

```
Form_PROJECT_<PROFILE>_SELF/
  form/<feature>/<NAME>[<pageCode>].form     ← SOURCE (XMI diagram: XFS or Dynamic)
  form-gen/<feature>/<NAME>.flc              ← GENERATED XFS form, off-limits
  form-gen/<feature>/<NAME>.rc               ← GENERATED Dynamic form, off-limits
  media/<feature>/<NAME>.media  →  media-gen/<NAME>.mlc
  images/                                     ← graphic-field images
```
- XFS `.flc` is copied (by the user, not you) to `C:\VCP-Pro\Base\forms\ptr\`. Dynamic `.rc` → registry
  `[TRANSACTION\GENERAL\DynamicPrintForms\<formName>]` (custom → `[CUSTOM\…]`). **You author only the
  `.form`.**

## 4. The `.form` (XFS) structure & fields

`<genericForm:Form name="…">` holds `formSize` (width×height in **character/RC units**) and `<fields>`:
- **fieldPosition** `x,y` · **fieldSize** `width,height` · **fieldOverflow** · **fieldInitialValue** ·
  **fieldType**.
- **Overflow** values: `TRUNCATE` (cut to area), `WORDWRAP` (multiline), `BESTFIT` (stretch/squeeze),
  `OVERWRITE`, `TERMINATE` (don't print if too big).
- **Field types**: `TEXT`, `MICR`, `OCR`, `MSF`, `BARCODE`, `GRAPHIC` (image), `PAGEMARK`; structural:
  **Frame**, **SubForm**, **Referenced SubForm**.
- Generated `.flc` field block:
  `XFSFIELD "NAME" BEGIN OVERFLOW TRUNCATE  CPI 12  SIZE 10,1  POSITION 0,0  INITIALVALUE "DISPENSED:" END`.

> Like `.wdw`, the `.form` is a **Graphiti diagram** — field *values/positions/sizes* are safe to set,
> but building a brand-new diagram's full layout is editor territory (positions are normally drawn).

## 5. How a field gets its value
- **Static text** → the field's **Initial Value** (`fieldInitialValue`).
- **Property** (runtime/DataDictionary) → set the field **Name** to a property; in the Form editor
  indexed props use **curly braces** `CCTAFW_PROP_X{1}` (vs `[1]` elsewhere). Add a **Format** (`#B`
  date, `#T` time, `#C` currency…). *(Select Property.)*
- **Printed Text ID** (multilanguage forms only) → **`PRINT_<formName>_<field>`** via *Select Text*;
  resolves to the translation in the current language. *(Branch to Text.)*
- **Host print data** → bound through the Dynamic-Form **Loop** into `CCTAFW_PROP_MULTI_FORM_CONTENT`
  (carrier properties like `PRINTER_DATA_UNICODE_n`).
- **Graphic** → image from `images/` or an absolute/`%ENV%` path.

## 6. NESTED FORMS (the focus)

There are **two** distinct nesting mechanisms — don't conflate them.

### 6A. XFS **Referenced SubForm** (embed into a `.flc`)
- On an **XFS Form**, a **Referenced SubForm** links (by **form NAME**) to an **external `.form`**.
- `.flc` has **no references** → Tooling **physically embeds** the referenced form's content inside a
  `SUBFORM` element in the host's `.flc`.
- **Rules:** XFS forms only (a Dynamic form can't be a subform on an XFS form); a **referenced form
  cannot itself contain a subform** (no `SUBFORM`-in-`SUBFORM` in `.flc`); referenced subforms can't be
  resized; available to **Project Developers**. If you override the subform via a feature dependency,
  you must **also override the parent in the same location** (the parent's `.flc` embeds the subform).

### 6B. Dynamic Form sub-forms (the product receipt — conditions + loops)
A **Dynamic Form** assembles **Dynamic Referenced SubForms** (the only element it allows), each
referencing a form **by NAME** (XFS or Dynamic; the language page-code suffix is appended at runtime).
They print **in `Position index` order** (drag to reorder). Each sub-form has three tabs:

- **Basic** — `Name` (target form), `Position index`, `Delete` (emit `-d` for that index → delete an
  inherited sub-form), `Override` (override an inherited sub-form → *Create copy in current file*).
- **Condition** — print the sub-form **only if** a check passes; **same syntax as the `CHECK_DATA`
  flow step**: `Type` (P=property, P_NUM, R=registry/parameter, CardClass), `Check` (the
  property/registry/cardclass), `Check Against` (value). Advanced mode = a free RC string with
  `AND`/`OR`, e.g. `P_NUM,CCTAFW_PROP_ACTIVE_IDCU_TYPE,!=3 AND P,CCTAFW_PROP_TRANSACTION_TECHNOLOGY,0`.
- **Loop** — **repeat the sub-form once per dataset** from **host array properties** (the
  mini-statement / list-of-checks / denominations mechanism; drives the flow step
  `BAS_PRINT_RECEIPT_MULTIPLE_FORMS`). Fields: `Max form index` (or a property; `-1` = all),
  `Fields per form`, optional `Header form` / `Footer form`, optional `Index property`, and
  **`Source properties`** (array props — each with `Start idx` + `Dataset size`) **copied sequentially
  into `CCTAFW_PROP_MULTI_FORM_CONTENT`**, which the repeated XFS sub-form's fields read.

- **Override existing** (Dynamic Form property) → emits a **`-dk`** at the start of the `.rc` to drop the
  parent/other-feature config for that form name (used to *replace* an inherited receipt assembly — see
  the COUT host-vs-client trap below).

> ✅ *Illustrative:* the product withdrawal receipt is a Dynamic Form assembling `HEAD`, `EMV`,
> `CARD_DATA`, `HOST_PRINT_DATA`, `FOOT` sub-forms; `HOST_PRINT_DATA` loops host print-data lines into
> `CCTAFW_PROP_MULTI_FORM_CONTENT`.

## 7. Page-code / language forms (ties to Text)

- A form whose name ends in a 2-digit suffix is a **Language form** for that page code
  (`FOOTER06`=English, `FOOTER04`=Spanish). At runtime the selected language's page code is appended.
- **No suffix = Multilanguage form** — requires the form **ENCODING = Unicode** *and* **all languages'
  `pageCode = -1`** in `settings.language` (Text). Only multilanguage forms can use **Printed Text IDs**.
- After **adding a language** (Text skill) you must provide its forms: RMB form project → **Add Forms
  Missing for Language** (target language suffix + source language). **Convert to multi-language form**
  switches a per-language form to Unicode multilanguage.

## 8. Workflows

### 8A. Change receipt content WITHOUT editing a form (do this first)
Many receipt values come from **Parameters/Text/Properties**, not the form. E.g. `ReceiptHeader1` /
`ReceiptFooter1` are **parameters** (`TRANSACTION\GENERAL\Receipt…`) surfaced via properties — override
the **parameter** (Parameter skill), not `HEAD.form`. Always check this first.

### 8B. Override a form (field change)
1. RMB the product `.form` → **Copy file(s) to feature for override** → your custom feature, **keeping
   the dependency**. *(Watch install-order traps — see 8D.)*
2. Edit fields: make room (resize the form grid), add a **Text** field (*Select Text* →
   `PRINT_<form>_<field>`, name auto-strips the `PRINT_<form>_` prefix) or a **Property** field
   (*Select Property* + **Format** + **Position**/**Size** in RC). Branch to Text/Property as needed.
3. Save → generates `.flc` (you don't apply it).

### 8C. Create a form / Dynamic Form
**New Form Diagram** → Name + content (empty / basic XFS / **Dynamic**) + container. Drop the surface,
then add **fields** (XFS) or **Referenced SubForms** (Dynamic) with their Condition/Loop config.

### 8D. Override the receipt *assembly* (host→client, replace sub-forms)
When a Dynamic Form (receipt) must use a different sub-form than an inherited/host one: override the
Dynamic Form, add/replace the sub-form, and tick **Override existing** so the inherited sub-form isn't
also used. (Install order matters: a later-installed feature's same-named form wins — e.g. the host
`COUT.form` in `feature_ndc_ddc_common_components` overrides the client one in `feature_dispense_notes`,
so copy to the *right* location.)

## 9. Branches

```
Form
 ├─ a printed label/text       → [Text skill](../text/SKILL.md)   (PRINT_<form>_<field>; multilanguage only)
 ├─ a field value (runtime)    → [Property skill](../property/SKILL.md)   (field Name = property, {n} index)
 └─ a value via a parameter    → [Parameter skill](../parameter/SKILL.md) (header/footer/options, often no form edit)
```
**Flow** branches into Form via the transaction's **FORM** parameter and the
`BAS_PRINT_RECEIPT_MULTIPLE_FORMS` step (Loop).

## 10. Validation checklist

- [ ] Checked first whether a **Parameter/Text/Property** controls the value (avoid needless form edits).
- [ ] Working only in the custom feature / `_SELF` layer; product `.form` untouched (override instead),
      placed in the **correct dependency/feature** (install-order aware).
- [ ] Fields have valid **position/size** (RC units) and an **overflow**; value source resolves
      (static / `PRINT_<form>_<field>` text / property / host loop).
- [ ] Multilanguage form ⇒ Unicode encoding + all `pageCode = -1`; per-language forms exist for every
      active language (Add Forms Missing for Language).
- [ ] Nesting: referenced subform exists; XFS subform isn't itself nested; Dynamic sub-form
      Condition/Loop properties valid; **Override existing** set when replacing an inherited assembly.
- [ ] No validation errors; did **not** edit/generate/run/apply any `.flc`/`.rc`; touched nothing in
      `form-gen/`.

## 11. Notes for authoring
- `.form` is a Graphiti diagram → **field values, positions, sizes, overflow, and sub-form
  Condition/Loop config are safe to set**; a brand-new form's full visual layout is finished in the
  editor.
- The XFS form structure (verified): `<genericForm:Form name="…"><formSize width=".." height=".."/>
  <fields name="…"><fieldPosition x=".." y=".."/><fieldSize width=".." height=".."/>
  <fieldOverflow overflow="TRUNCATE"/><fieldInitialValue value="…"/></fields></genericForm:Form>`.

## 12. Reusing this skill in a NEW project

A new project has only the **default VCP base** — the AMB/`QT_` forms above don't exist there.
1. Substitute feature names + project **prefix**.
2. Prefer Parameter/Text/Property changes; override forms only when layout/fields must change.
3. XFS→`.flc` / Dynamic→`.rc`, nesting (Referenced SubForm + Dynamic Condition/Loop), page-code rules,
   and override behavior are identical.

Runtime needs: `Readme.md` (rules) + this skill + companions it branches into (Text, Property,
Parameter). No General Documentation travels.
