---
name: Screen (View Key)
description: >
  Create or override VCP-Pro screens — View Keys (Dialogs) shown to the customer. A .dialog configures
  an HTML view (via .htmldef metadata) and generates per-form-factor .rc (touch/softkey) + GUI JSON.
  Use when a Flow DialogActivity needs a screen, or to change a screen's buttons/timeouts/displayed
  data. Companion skill — Flow branches into this one; it branches into Text/Property. General /
  reusable.
---

# Screen (View Key)

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules: never edit the original VCP base — override
> into the project's custom feature (`QT_`/`feature_qt_base` here; your project's own custom feature
> elsewhere); never touch, generate, run, or apply any `.rc`/`.json`; edit only the source (`.dialog`,
> and `.htmldef` when metadata must change); `dialog-gen/`, `commondef-gen/`, `json-gen/` are generated
> output, off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Goal** — one of:
   - **(A) Override** an existing product view key (change buttons / timeouts / displayed data).
   - **(B) Create a new view key** (a new screen, usually for a Flow DialogActivity).
   - **(C) Convert** a template-based view key to individual so it can be customized.
2. **View key name** — must be **unique per view set** (e.g. `TransactionSuccessful`,
   `QTHostItemQuestion`). For a new transaction, these are the `LNBDonation*`-style names a flow shows.
3. **Which HTML view** it's based on — the `FileName`/`url`/HTML View (e.g. `message`, `question`,
   `amountentry`, `selection`, `emvapplicationselection`, `balshowdata.htm`). For an override, the
   view comes from the existing one.
4. **What to change/configure** — buttons (CommandConfig), timeouts, popup behavior, result mapping,
   amount/selection config, and **what data to display** (which properties/display variables).
5. **Form factor(s)** — **touch**, **softkey**, or both. Some screens need different config per view set.
6. **Context** — usually **APP** (GUIAPP); **DM** (GUIDM) only for Vynamic Marketing.
7. **Dependencies (branches)** —
   - the screen's **texts/labels** (`GUI_<ViewKey>_<Label>`) → [Text skill](../text/SKILL.md)
   - **display variables / viewstate properties** it shows → [Property skill](../property/SKILL.md)
   - if the HTML view needs a parameter/value the **metadata** doesn't have → override the `.htmldef`
8. **Target project context** — the feature + project **prefix**.

> After the answers are in, run the matching workflow (§5). Branch out for texts/properties, then return.

## 1. What this skill covers (and who branches in)

A **View Key** (a.k.a. **Dialog** / screen) is the screen the ATM shows the customer. It is a
**configuration of an HTML view** (a VueJS component with a route, e.g. `idlepresentation`) plus its
**texts**. The same HTML view backs many view keys (e.g. `selection` → `MenuSelection`,
`AccountTypeSelection`). Stored as a **`.dialog`** file.

- A **Flow's DialogActivity** (`DISPLAY_VIEW`) references a view key **by name** (= the `.dialog`
  filename, unique per UI Context). **This is how Flow branches into this skill.**
- Tooling knows what's configurable from the view's **metadata** (`.htmldef`); a view key must stay
  **in sync** with its `.htmldef`.

> ⚠️ Worked examples cite this project's `QT_`/`feature_qt_base` dialogs **as illustration only** — they
> don't ship. A new project has only the **default VCP base**; create your own in your own feature.

## 2. The two-project model

| File | Project | Holds |
|---|---|---|
| `*.dialog` | **Screen_PROJECT_<PROFILE>** | the **view keys** (screen configurations) — in `dialog/<feature>/` |
| `*.htmldef` | **Screen Metadata Project** | **view definitions** (metadata per HTML view: which categories/parameters/elements/UI-labels are available). The only metadata project that generates rc. |
| `configuration.commondef` | Screen Metadata Project | common UI config — named **timeouts**, **view sets**, types, `ContextConfiguration` (registry keys/paths) |
| `template.htmldef` | Screen Metadata Project | a base holding all supported parameters, for creating new metadata |

A view key references its `.htmldef`; **surplus** categories/elements/values on the view key (not in
the metadata) are validation errors. If a view needs a parameter the metadata lacks → **override the
`.htmldef`** first, then use it in the view key.

## 3. Project layout & generated outputs

```
Screen_PROJECT_<PROFILE>_SELF/
  dialog/<custom-feature>/[<viewset>/]<ViewKey>.dialog   ← SOURCE (you edit this)
  dialog-gen/<feature>/<touch|softkey>/<ViewKey>.rc      ← GENERATED per FORM FACTOR (two files, same name)
  commondef-gen/<context>/<viewset>/screen.rc            ← GENERATED from configuration.commondef
  json-gen/GUIAPP|GUIDM/ BusinessData.json, LocalizedText.json, LanguageMappings.json, CustomFormats.json
```
- Each `.dialog` → **one `.rc` per view set** (touch + softkey) under `dialog-gen/`, containing the
  config as **JSON**. Applied to `[CCOPEN\GUI\GUIAPP\Services\UIMapping\<viewset>]` (you don't apply it).
- A view key placed directly under a feature (no viewset subfolder) emits the same rc for **all** view
  sets; put it under `softkey/` or `touch/` only when a view set needs different config.

## 4. View key TYPES (pick correctly)

| Type | What it is |
|---|---|
| **Individual** | A concrete, fully configurable screen. **Used directly / called from a Flow.** Cannot be a base for others. *(default for new screens)* |
| **Template** | Provides shared config (timeouts/buttons) other view keys reuse. **Cannot be called from a Flow.** |
| **Template-based** | Reuses a template's **entire** config; only the name/UI-labels differ, **no changes allowed**. To customize → **convert to Individual** (breaks the template link). |

For a screen a Flow will show → **Individual**.

## 5. Workflows

### 5A. Override an existing view key
1. In the Screen tool, right-click the product `<ViewKey>.dialog` → **Copy file(s) to feature for
   override** → target your custom feature, **keeping the dependency** to the original feature. Work
   through the **View Key Refactoring Wizard** (lists affected/related view keys; Finish).
2. Make the change in the **Configuration** pane — e.g. under **CommandConfig** set a button's value
   (`BUTTON_IDLE_LOOP_RIGHT` → **Default Value `HIDDEN <3>`** to hide the Main-Menu button), adjust
   **Timeouts**, **PopUp**, **ResultMapping**, displayed data, etc. Branch out for any new text/property.
3. **Save** → generates the `.rc` for **both** view sets (touch + softkey).

> ✅ *Illustrative (this project):* `IdleLoopPresentation` overridden into `feature_qt_base/feature_base`
> to hide a button; `QTHostItemQuestion.dialog` (Type `generic`, FileName `question`) configures
> CommandConfig buttons (CANCEL/PRINT/YES/NO/OTHER), Timeouts (`InputTimeout`), ResultMapping, etc.

### 5B. Create a new view key
1. **New ▸ View Key** → Browse your custom feature → enter the **Name** (e.g. `TransactionSuccessful`)
   → choose **type/context** (Individual) → select the **HTML view** (e.g. `message`, `question`,
   `amountentry`, `selection`) → Finish.
2. **Configure** it: set timeouts/popup/result mapping, buttons (CommandConfig), and bind the data to
   display. (Example: a success screen — turn **off the timeout popup** and **map the timeout result to
   the success RC** so it shows info and continues.)
3. Branch out: create the screen's **texts** (`GUI_<ViewKey>_<Label>`) via the Text skill, and any
   **display-variable/viewstate property** via the Property skill; then return.
4. **Save** → generates the per-viewset `.rc`. (A view key with no text shows an empty screen — Text is
   required to finish it.)
5. **Wire it in:** the Flow **DialogActivity** references this view key by name.

### 5C. Convert template-based → individual
Use when you must customize a template-based view key: **Convert to Individual View Key** (merges the
template's metadata + config into the view key; breaks the template link — review the Refactoring
Wizard carefully; not auto-revertible).

## 6. The `.dialog` structure & how it displays data

```
Dialog <Name> {
  Type: <individual|generic>
  FileName: <htmlView>          // the HTML view, e.g. question / message / amountentry
  DefaultDialog: false
  Parameter {
    Category "<Cat>" { ServiceClass: "<svc>"  Element "<key>" { DefaultKey: "<value-from-metadata>" } }
  }
}
```
**Common Categories:** **CommandConfig** (buttons → command IDs / viewstate; keys like `YES`,`NO`,
`CANCEL`,`PRINT`,`OTHER`,`ACCEPT`), **InputConfig** (`requestSupport`, `autoUpdateOnLanguageChange`,
`foreignCurrencyConversion`, `beep`), **Timeouts** (`timeout` = `InputTimeout`/`ConfirmationTimeout`/
`MessageTimeout`/…), **PopUp** (`ontimeout`,`oncancel`), **General** (`url`,`privateInput`),
**ResultMapping** (map a result/timeout to an outcome), **ReloadTrigger** (`reload`); plus view-specific
ones like **config** (amount entry: `decimal`,`maxAmount`,`minAmount`) and **priorities** (selection
order/prominent/submenus).

**How a screen shows data:**
- **Display variables / properties & viewstate** — referenced inside values as
  **`[&<PROPERTY>;;<fallback>&]`**, e.g. `[&CCTAFW_PROP_MAX_AMOUNT_ACT;;0&]`,
  `[&VAR_MIXTURE_SELECTION_VIEWSTATE_S;;3&]`. Resolved from the **Property** project (then overridden by
  **Runtime Data**). This is the link to the NDC **Mapping** outputs (e.g. the balance display
  variables shown on `balshowdata.htm`).
- **Texts (UI Labels)** — bound by Text IDs **`GUI_<ViewKey>_<Label>`** (wildcard `GUI_*_<Label>`). UI
  labels are **not stored in `.dialog`** — they come from the **Text** project and are shown
  dynamically.
- **Buttons** — CommandConfig maps a button element to a **command ID** (`"0"`, `"3"`) or a viewstate
  (`0`=enabled,`1`=pressed,`2`=disabled,`3`=hidden).

## 7. Branches (this skill calls others)

```
Screen / View Key
 ├─ needs a label/message      → [Text skill](../text/SKILL.md), return       (GUI_<ViewKey>_<Label>)
 ├─ shows a property / viewstate → [Property skill](../property/SKILL.md), return   ([&PROP;;default&])
 ├─ HTML view needs a new param  → override the .htmldef metadata, then use it
 └─ runtime/test values          → RuntimeData (simulates the client; feeds BusinessData.json)
```
And **Flow** branches **into** this skill (DialogActivity → view key by name).

## 8. Validation checklist

- [ ] Working only in the custom feature / `_SELF` layer; product `.dialog`/`.htmldef` untouched.
- [ ] View key **name unique per view set**; **Individual** type if a Flow will call it.
- [ ] In sync with its `.htmldef` (no surplus categories/elements/values; override the `.htmldef` if a
      new parameter is genuinely needed).
- [ ] UI labels **not** saved in the `.dialog`; texts created via Text (`GUI_<ViewKey>_<Label>`).
- [ ] Display variables use `[&PROP;;default&]` and the properties exist (branched to Property).
- [ ] Correct **view set(s)** (touch/softkey) and **context** (APP/DM).
- [ ] No validation errors (else no/partial generation).
- [ ] Did **not** edit/generate/run/apply any `.rc`/`.json`; touched nothing in `*-gen/`.

## 9. Source-file template (copy and adapt — no AMB files required)

```
Dialog <ViewKey> {
  Type: individual
  FileName: <htmlView>            // e.g. message | question | amountentry | selection
  DefaultDialog: false
  Parameter {
    Category "CommandConfig" { ServiceClass: "commandconfig"
      Element "YES" { }  Element "NO" { }  Element "CANCEL" { }
    }
    Category "Timeouts" { ServiceClass: ""
      Element "timeout" { DefaultKey: "InputTimeout" }   // or ConfirmationTimeout / MessageTimeout
    }
    Category "PopUp" { ServiceClass: "popup"  Element "ontimeout" { } }
    Category "ResultMapping" { ServiceClass: "resultMapping"  Element "2" { }  Element "3" { } }
    Category "General" { ServiceClass: ""  Element "url" { DefaultKey: "DEFAULT" } }
  }
}
ToolingVersion { modelVersion "1.00"  toolVersion "3.2.2.3" }
```
To show a property value, set an element's value to `[&<PROPERTY>;;<fallback>&]`. Texts come from the
Text tool as `GUI_<ViewKey>_<Label>` — not from this file.

## 10. Reusing this skill in a NEW project

A new project has only the **default VCP base** — the AMB/`QT_` dialogs above don't exist there.
1. Substitute the feature names and the project **prefix**.
2. Create **Individual** view keys for screens a Flow will call; override product view keys into your
   own feature, keeping the dependency.
3. Per-view-set generation (touch/softkey), the `[&PROP;;default&]` display syntax, `GUI_<ViewKey>_*`
   texts, and override rules are identical.

Runtime needs: `Readme.md` (rules) + this skill + companions it branches into (Text, Property). No
General Documentation travels.
