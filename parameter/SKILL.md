---
name: Parameter
description: >
  Create, override, or extend VCP-Pro registry Parameters: base-parameter definitions (.metadata)
  + real parameters and overrides (.parameter) that generate registry .rc files. Use when a flow,
  an NDC transaction, or any feature needs a configuration value created or changed (e.g. a new
  transaction's TRANSACTION\<CODE> settings, enabling/disabling a function, a device requirement,
  a receipt option). Companion skill — other skills branch into this one. General / reusable.
---

# Parameter

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules apply: never edit the original VCP base —
> override into the project's custom feature (`QT_`/`feature_qt_base` here; your project's own custom
> feature elsewhere); never touch, generate, run, or apply any `.rc`; edit only the source files; the
> `src-gen/` folders are generated output, off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **What is the goal?** One of:
   - **(A) Override** an existing product parameter's *value* (e.g. disable a function, change a device
     requirement).
   - **(B) Create a new parameter** (a base definition + a real parameter using it).
   - **(C) Add a set of parameters** for a new transaction/feature (many params at once — the
     "new transaction" workflow).
2. **Which parameter(s)?** For each: **Name**, **Section** (registry path, e.g. `TRANSACTION\DON`),
   **Type** (Boolean / String / Numerical / Map / Multi Map; or Array / Override / Virtual /
   Dynamic Set), **Value**, and the **target value/meaning**.
3. **For an override:** the **original** parameter (its `Section.Name` and the product feature it lives
   in). Reminder: you can only override the *original* (first occurrence), never an existing override.
4. **For a new base parameter:** **default**, and any validation (Map items, min/max, regex, etc.).
5. **Group / output file:** which `.rc` file the parameter belongs to (group name → file), or create a
   new group.
6. **Target project context:** the profile/feature to write into and the project's custom feature +
   **prefix** (the new project's equivalent of `QT_` / `feature_qt_base`).
7. **Branched in from another skill?** If a Flow or NDC step asked for this parameter, capture the exact
   Name/Section/Type/Value it needs, create it, and return to the caller.

> After the answers are in, proceed with the matching workflow (§5).

## 1. What this skill covers (and when others branch in)

A **Parameter** is a static configuration value written to the Windows registry and read by the ATM
client at install time. The Parameter tool can write **any** part of the registry not owned by a
specialized tool (Flow, Text, Journal, Screen own their own). **No naming convention except: no spaces
in names.**

### What actually lands in the registry (mental model)
- A **real parameter** *is* a registry entry, in three parts: **Section** = registry path (relative to
  `HKLM\SOFTWARE\WincorNixdorf\ProTopas\CurrentVersion`), **Name** = the key, **Value** = the value.
  e.g. `"TRANSACTION\BAL" "RETURN_CARD" "2"` → key `RETURN_CARD` = `2` under `…\TRANSACTION\BAL`.
- **You don't write the registry directly.** You author the **source** (`.parameter`); the tool
  **generates** a `.rc`; the **install process** writes that `.rc` into the registry. (You never run/
  apply the `.rc` — the user does.)
- **NOT stored in the registry:** the **base parameter** (`.metadata`) — it's only the *definition*
  (type/default/validation), no registry entry on its own; and **Virtual parameters** (and a Dynamic
  Set container) — they have **no Section** and only set *other* real parameters.
- The **`default`** is a *fallback*, not necessarily written: it's the value a component uses when it
  **cannot read** the parameter from the registry.
- Two registry areas: product fixed values in **CurrentVersion**, your applied overrides in **Custom**
  (see §4 / [Readme.md](../vcp-start/SKILL.md) §3).

This skill is a **companion** that other skills branch into:
- **Flow** — an element needs a parameter to exist (`PARAMETER;<NAME>,<SECTION>`), or a new transaction
  needs its `TRANSACTION\<CODE>` settings → come here, create them, return.
- **NDC-Transaction OpCode** — an opcode keyword of type `PARAMETER` references a parameter → create it
  here, return.

> ⚠️ Worked examples below cite this project's `QT_` / `feature_qt_base` files **as illustrations only**
> — they do **not** ship. A new project has only the **default VCP base**; you create your own override
> in your own custom feature. Use the §11 templates to author from scratch.

## 2. The two-project / two-file model ("define once, use often")

| File | Project | Holds | Editor |
|---|---|---|---|
| `*.metadata` | **ParameterMetadata_PROJECT** (one per workspace) | **Base parameter definitions** — the catalog: name, type, default, validation. | Meta Data editor |
| `*.parameter` | **Parameter_PROJECT_<PROFILE>** (profile/feature scoped) | **Real parameters** (reference a base def + give a Section + Value) and **Overrides**. | Parameter editor |

- The **generator** reads `*.parameter` (+ the referenced `*.metadata`) → emits `*.rc`. **Nothing is
  generated from `*.metadata` alone** — metadata is only referenced.
- A real parameter **references** its base definition by `href`: `mapbaseparameter
  href="<File>.metadata#<NAME>"`. An override **references** the original real parameter by `href`:
  `realparameter href="<File>.parameter#<SECTION>.<NAME>"`.

## 3. Project layout

```
ParameterMetadata_PROJECT/
  src/<feature>/<name>.metadata           base parameter definitions (catalog)

Parameter_PROJECT_<PROFILE>_SELF/
  src/<custom-feature>/<dep-feature>/<name>.parameter    real params + overrides
  src-gen/<custom-feature>/<dep-feature>/<group>.rc      ← GENERATED, off-limits
```

`<custom-feature>` = your override feature (here `feature_qt_base`). `<dep-feature>` = the product
feature whose parameter you override/extend (keeps the **dependency** to the original). The
`<group>.rc` file name comes from the **group** the parameter is assigned to.

## 4. Golden rules (every workflow)

- **Never edit product parameters directly.** Override/create into your custom feature.
- **Override only the ORIGINAL parameter** (the first occurrence across your features). You cannot
  override a parameter that is already an override — find the original first
  (right-click → *Show overrides and customizing* shows occurrences and which one "wins"; last in
  installation order wins).
- **Best practice:** do **not** add new base parameters to product `.metadata`. Create your **own**
  `.metadata` file in your custom feature and define base parameters there.
- **Registry has two areas** (see [Readme.md](../vcp-start/SKILL.md) §3): **CurrentVersion** = the product's
  fixed records (cannot be deleted — to stop using one you create a parameter with a **delete flag/
  option**); **Custom** = where applied changes land. You **never run or apply** the `.rc` — you only
  author the source.

## 5. Workflows

### The change levers (read first — this is how you actually change behavior)
The documentation defines **two ways** to change a parameter. Because our golden rule is *override,
don't edit the original*, you use the **Recommended** way — but know both:

- **Simple Customizing** — as a Project Developer you can **only change the value** of an existing
  parameter (you don't own the product profile, so you cannot redefine it). The generator emits a
  delta `.rc` for the **changed values only**. Fast, but it mixes the change into the product profile
  and is *not* the clean approach.
- **Recommended Customizing (project feature + Override)** — the clean separation that matches the
  golden rules and **is the `QT_` / `feature_qt_base` layer**. Five documented steps:
  1. Create your **own feature** (in `Administration_PROJECT/.../customization.configuration`).
  2. **Add it to the profile** (`product.profiles`).
  3. *(optional)* Create your **own `.metadata`** for any new base parameters.
  4. *(optional)* Create your **own `.parameter`** definitions for any new parameters.
  5. Create **Overrides** for the product parameter values you need to change.

**The single most powerful lever = the Override Option** (the 4th value in the generated `.rc`, §7).
It lets you do far more than replace a value — you can **append/remove a list entry**
(`APPEND` / `REMOVE` / `CHECK_APPEND` / `CHECK_REPLACE`), **delete a parameter** (`DELETE`), or
**delete a whole section** (`DELETE_SECTION`). This is also the **only** way to stop using a product
record in **CurrentVersion** (which cannot be deleted directly — you emit a `DELETE` / `DELETE_SECTION`
instruction that lands in **Custom** with a delete flag). Picking the right Option is usually the
crux of a real change.

### 5A. Override an existing parameter's value
Use when the value exists in the product and you only need to change it.
1. Identify the **original** parameter (Section.Name + product feature). Confirm it is not already an
   override.
2. In the Parameter editor, create an **Override** of that parameter into your custom feature, in the
   dependency folder for the original feature: `src/<custom-feature>/<original-feature>/`.
3. Set the new **Value** (and **Option/Argument** if needed — see §7).
4. Save → the override generates into the original parameter's **group** `.rc` (you don't run it).

> ✅ *Illustrative (this project):* `feature_qt_base_balance_inquiry.parameter` overrides
> `feature_balance_inquiry.parameter#TRANSACTION\BAL.RETURN_CARD` to value `2`. Generated:
> `"TRANSACTION\BAL" "RETURN_CARD" "2"` under "Overrides of Real Parameters" in `function.rc`.

### 5B. Create a new base parameter + real parameter
Use when the value does not exist yet (including "delete a product record" via a placeholder base).
1. **Ensure a custom `.metadata` file** exists in your feature (create one in
   `ParameterMetadata_PROJECT/src/<custom-feature>/` if not).
2. **Create the base parameter** in that `.metadata`: choose the **type**, set **Name**, **default**,
   and validation. (e.g. `NumericalBaseParameter name="FASTCASH_DEFAULT_AMOUNT" default="2500000"
   max="20000000"`.)
3. **Create the real parameter** in the `.parameter` file: same **type** as the base; set **Name**,
   **Section** (registry path), **Value**, **Group**, and reference the base via `href`.
4. Save → generates `"<SECTION>" "<NAME>" "<VALUE>"` into the group's `.rc`.

### 5C. Add a set of parameters for a new transaction/feature (multi-step)
This is the "several steps" sequence (e.g. making a new transaction button appear). The Transaction
Framework treats every `TRANSACTION\<CODE>` folder (except `GENERAL` and `STARTUP`) as an **internal
function selection code**. So a new transaction `<CODE>` is created by writing its parameters.
1. Create one **`.parameter` file** for the feature (e.g. `feature_<custom>_<txn>.parameter`).
2. Create the **groups** it needs (group **Name** → output **File**, e.g. `General → general.rc`,
   `ErrorManagement → errmgr.rc`).
3. Add the parameters, each under a **UI Area**, with its **Type**, **Section**, **Value**, **Group**.
   Typical set for a new transaction `<CODE>`:
   - `FUNCTION_SELECTION_CODE` (String, hidden, `TRANSACTION\<CODE>`) — the **host** FSC (e.g. `DN`).
     ⚠️ distinct from the internal code `<CODE>` (the folder name itself).
   - `AUTHORIZE` (Map, `TRANSACTION\<CODE>`), `RETURN_CARD` (Map), `RECEIPT` (Map), `FORM` (String) —
     transaction behavior.
   - Device requirements (Map: 0 not installed / 1 optional / 2 mandatory) under
     `TRANSACTION\<CODE>\DEVICES`: `CARD_READER`, `EPP`, `RECEIPT_PRINTER`, …
   - Host-protocol extensions via **Override with `Option=CHECK_APPEND`** (e.g. append `<DN>` to
     `CCHPFW\BASIC_HPFW2\CONTROL\AUTHORIZATION` / `\FINALIZATION`).
4. Save → each group generates its `.rc`.

> This workflow commonly **branches out**: the new transaction also needs Flow (the `FX_<CODE>` flow),
> Text (button label), Screen (view key), and possibly NDC (host opcode). Create the parameters here,
> then return to the orchestrating skill.

## 6. Parameter types (reference)

**Basic** (each has a metadata base def):
- **Boolean** — true/false; optional value **Mapping** (True Value / False Value, e.g. `0`/`1`).
- **String** — text; optional **regex** (`Expression`) + **Hint**; optional **Binary**.
- **Numerical** — integer; **min/max** range *or* an allowed **Values** list; optional **Modulo**.
- **Map** — enum / combo: each item has a **Value** (emitted) + **Description** (shown). Single value.
- **Multi Map** — multi-select Map; combine via **Sum** (power-of-2 values, no `0`) or **Delimiter**.
  *No Multi Map arrays.*

**Composite / special:**
- **Array** — repeat a basic type/Map across indices: Name must contain `{0}` (→ index); **Start**
  (0/1), **Min**, **Max** (`-1` = unlimited). e.g. `Dispense_Amount_{0}`.
- **Override** — change one existing real parameter's value (§5A); inherits everything except value &
  group; carries an **Option** (§7).
- **Virtual** — one combo that sets several real parameters at once (Rule Sets; ≥2). Rarely used; not
  stored in registry.
- **Dynamic Set** — let the editor add/delete sub-sections at edit time (e.g. EMV AIDs). Rarely used.
- **Metadata Based** — shortcut: pick any base param and the tool creates a real param of that type
  (you don't need to know the exact type up front).

> **Type cannot be changed after creation** — to change type, delete and recreate.

## 7. Generation to `.rc`

- **One Group → one `.rc`** (group `function` → `function.rc`). Special group file **`clean.rc`** is
  processed **first** (used by `DELETE_SECTION`).
- **Entry shape:** `"<SECTION>" "<NAME>" "<VALUE>"` with an optional **4th item** = override Option/
  Argument, or `"BINARY"` for binary strings.
- **Arrays:** one entry per index (`{0}` → index). **Dynamic Set:** `{0}` → sub-section name.
- **Delete-if-default:** emits `-dk` when the value equals the default (if that option is set).
- The generated file has sections: *Real Parameter*, *Virtual Parameter*, *Overrides of Real
  Parameters*, *Overrides of Virtual Parameters*, *Dynamic Set*.

**Override Options** (4th value; processed at install time):
`NONE` · `APPEND` (add to existing) · `REMOVE` (remove from existing) · `DELETE` (delete the
parameter) · `CHECK_APPEND` (add only if absent, **Argument** = delimiter) · `CHECK_REPLACE` (replace
the **Argument** value with the new one) · `DELETE_SECTION` (delete a whole section; **Argument** =
section; must use a `clean.rc` group; no real-parameter reference).

## 8. Override & scope rules

- Override lands in `src/<custom-feature>/<original-feature>/` — keep the **dependency** to the feature
  that owns the original parameter.
- Placement is validated: a parameter from `feature_a` overridden when `feature_b` installs belongs in
  `src/feature_b/feature_a` (quick-fixes exist for misplacement).
- **Inherited** parameters show a marker; *Create Override* seeds the override with the current value.
- *Restore from parent* / *Remove same overriding entries* discard your delta and fall back to product.
- Multiple overrides may target the same parameter (e.g. `DELETE` then `NONE`) — generation order =
  definition order.

## 9. Relationship to other tools

- **Properties are NOT parameters.** Parameters = static registry config set at install time;
  Properties = runtime values used during a transaction. A Property/Runtime-Data need → that skill.
- Sibling generators (Flow, Text, Journal, Screen) emit their own `.rc` for their domains; Parameter
  owns everything else.
- The **scope/profile model** (features, `customization.configuration`, `product.profiles`) lives in
  `Administration_PROJECT` — the same model that drives all overriding.

## 10. Validation checklist (before declaring done)

- [ ] Working only in the custom feature / `_SELF` layer; product files untouched.
- [ ] For overrides: targeted the **original** parameter (not an existing override); placed in the
      correct dependency folder.
- [ ] New base parameters live in a **custom `.metadata`**, not a product one; real parameter type
      matches its base; Name has no spaces; Array names contain `{0}`.
- [ ] Each parameter assigned to a **Group** (→ the intended `.rc`); new groups created if needed.
- [ ] No validation error markers (a model with errors generates no `.rc`).
- [ ] You did **not** edit, generate, run, or apply any `.rc`, and touched nothing in `src-gen/`.

## 11. Source-file templates (copy and adapt — no AMB files required)

**Base definition — `*.metadata`** (in your custom feature):
```xml
<?xml version="1.0" encoding="UTF-8"?>
<metadata:ParameterMetaData xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:metadata="http://www.wincornixdorf.com/metadata">
  <baseparameters xsi:type="metadata:NumericalBaseParameter" name="<NAME>" requiresReboot="false" default="<DEFAULT>" max="<MAX>"/>
  <!-- other types: StringBaseParameter | BooleanBaseParameter | MapBaseParameter | MultiMapBaseParameter -->
  <toolingVersion modelVersion="1.2" toolVersion="3.2.2.3"/>
</metadata:ParameterMetaData>
```

**Real parameter (new value) — `*.parameter`:**
```xml
<?xml version="1.0" encoding="ASCII"?>
<parameter:Definition xmi:version="2.0" xmlns:xmi="http://www.omg.org/XMI" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:parameter="http://www.wincornixdorf.com/parameter" feature="<custom_feature>">
  <uiareas name="General" alias="General">
    <parameters xsi:type="parameter:MapParameter" name="<NAME>" alias="<NAME>" section="TRANSACTION\<CODE>" group="<group>" value="<VALUE>">
      <mapbaseparameter href="<File>.metadata#<NAME>"/>
    </parameters>
  </uiareas>
  <groups>
    <group name="<group>" file="<group>.rc"/>
  </groups>
  <toolingVersion modelVersion="1.0" toolVersion="3.2.2.3"/>
</parameter:Definition>
```

**Override (change existing value) — `*.parameter`:**
```xml
<uiareas name="General" alias="General">
  <parameters xsi:type="parameter:ParameterOverride" group="<group>" value="<NEW_VALUE>">
    <realparameter xsi:type="parameter:MapParameter" href="<OriginalFile>.parameter#<SECTION>.<NAME>"/>
  </parameters>
  <!-- CHECK_APPEND example: add option/argument attributes per the editor; emits the 4th rc value -->
</uiareas>
```
Generated rc: `"<SECTION>" "<NAME>" "<NEW_VALUE>"` (+ optional 4th = option/argument).

## 12. Reusing this skill in a NEW project

A new project has only the **default VCP workspace** — the AMB/`QT_` files above do not exist there.
1. Substitute the profile/feature names and the project's **property/feature prefix**.
2. Create a custom `.metadata` in your feature for any new base parameters.
3. Override product values into `src/<custom-feature>/<original-feature>/`, keeping the dependency.
4. File formats, generated-rc structure, types, and override rules are identical.

Runtime needs: `Readme.md` (rules) + this skill. No General Documentation travels.
