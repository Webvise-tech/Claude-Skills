---
name: Flow
description: >
  Create or override VCP-Pro business/transaction flows — the BPMN-style state machine (.wdw) of
  Activities, DialogActivities, Subprocesses, Gateways and Events connected by Return Codes, generated
  to CCSTPTAB .rc step tables. Use when implementing or changing a transaction's logic (a new FX_
  transaction flow, an ST_ sub-flow, or overriding a product flow). The ROOT/spine skill — it branches
  into Property, Parameter, Screen, Text, NDC. General / reusable.
---

# Flow

> **Read [Readme.md](../vcp-start/SKILL.md) first.** Golden rules: never edit the original VCP base — override
> into the project's custom feature (`QT_`/`feature_qt_base` here; your project's own custom feature
> elsewhere); never touch, generate, run, or apply any `.rc`; edit only the source (`.wdw`); `src-gen/`
> and `docImages/` are generated output, off-limits. **Never auto-layout** a flow on save (it destroys
> readability/diffs — click *No*).

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit anything until you have the answers. **Never assume or invent inputs.** If the
user says "do whatever is needed" without the data, **ask for it.** Ask only what's missing.

1. **Goal** — one of:
   - **(A) Override** an existing product flow (change its logic without editing the product).
   - **(B) Create a new flow** (an `FX_` transaction entry, or an `ST_` reusable sub-flow).
   - **(C) Modify** a flow you already own (add/rewire elements).
2. **Which flow / what transaction?** The flow name (e.g. `FX_<CODE>`, `ST_<FEATURE>_<Name>`) and what
   it should do.
3. **Flow/project type** — **Transactional** (TaFW), **SOP**, or **Host Protocol** (the type changes
   how Subprocess/Gateway behave and which Metadata applies).
4. **The logic** — the steps in order, each step's **Action** (or sub-flow, or view), and **which
   Return Code goes where** (every RC must have a target). For an override: the product flow + its
   **caller(s)**.
5. **Dependencies (branches)** — does any step need something that doesn't exist yet?
   - a **View Key** to display → [Screen skill](../screen-viewkey/SKILL.md)
   - a **Property** (gateway check / `SET_PROPERTY`) → [Property skill](../property/SKILL.md)
   - a **Parameter** → [Parameter skill](../parameter/SKILL.md)
   - **Text** (messages) → [Text skill](../text/SKILL.md)
   - an **Action / RC** not in Metadata → [Flow Metadata](../flow-metadata/SKILL.md) (add the action there first)
   - host opcode/next-state/mapping → [NDC-Transaction OpCode](../ndc-transaction-opcode/SKILL.md)
   - a step must **record to the audit/protocol log** (`BAS_WRITE_JOURNAL` action + Journal ID) → [Journal skill](../journal/SKILL.md)
6. **Target project context** — the profile/feature + project **prefix** (equivalent of `QT_` /
   `feature_qt_base`).

> After the answers are in, run the matching workflow (§5). Branch out for each missing dependency,
> then return.

## 1. What this skill covers (the spine)

A **Flow** is the business logic of a transaction: a BPMN-style **state machine** of **elements**
connected by **Return Codes (RCs)**. It is the **root** skill — a transaction *is* a flow, and the
flow is what invokes everything else (it calls the host via a host-authorization Subprocess that uses
the **NDC** config, shows **Screens**, reads **Properties**, etc.).

- Source: **`.wdw`** (an Eclipse/Graphiti **XMI diagram**). Generated: **`.rc`** (a flat
  `CCSTPTAB\<flow>\<step>` step table) under `src-gen/` + a `docImages/*.png` render. Available Actions
  and their RCs come from **Flow Metadata (`.fmd`)**.

> ⚠️ Worked examples cite this project's `QT_` / `feature_qt_base` flows **as illustration only** — they
> do not ship. A new project has only the **default VCP base**; you create your own override/new flow
> in your own feature.

## 2. The flow model — elements & connections

**Elements** (XMI `<elements xsi:type="flow:...">`):

| Element | Role | Key attributes |
|---|---|---|
| **Activity** | run a fine-grain **Action** | `action="<ACTION>"`, `parameter="..."` (e.g. `SET_PROPERTY` `"QT_HOST_TRANSACTION_PHASE,OLD_PIN"`, `BAS_COPYDATA`) |
| **DialogActivity** | show a screen | `action="DISPLAY_VIEW"` + `<contextViewKeys viewKey="..." parameter="" context="Default"/>` |
| **TimedActivity** | Action + watchdog timer | watchdog seconds → fires a `TimerEvent` on timeout |
| **SubProcess** | call another flow (`CALL_SCRIPT`) | `fileref="...\X.wdw" flowref="X" context="Default"` + `<returncodes name="0" description="..."/>` |
| **Exclusive Gateway** | branch on data (`CHECK_DATA`; HP: `SWITCH_ON_DATA_ITEM`) | Type (Property/Parameter/DC/…), Check, Check Against |
| **Complex Gateway** | run Actions/flows in **parallel** | sync mode (AUTOCANCEL/WAITFORALL/WAITFOR\<n>/NONE), ≤4 calls |
| **StartEvent** | entry point (one) | → generated `STEP_START` |
| **EndEvent** | exit + return code | `result="<RC>"` (e.g. `0` happy, `1` failed, `5` ScriptError) |
| **AbortEvent** | error/abort target (one) | usually routes to a `ScriptError` EndEvent (RC 5) |
| **TimerEvent / TerminateEvent** | watchdog timeout / terminate | pair together |
| **Reference** | mirror of another element (layout/self-loop) | `activityref="..."` |
| **Comment** | annotation (no rc output) | — |

**Connections** are directional and carry the routing:
- **Sequence** — unconditional (only one per source).
- **Conditional** — tagged with the source's **RC**; routes each return code to its target. *Every RC
  a source can return must have a target* (or it's a validation error). In the generated `.rc` these
  become the positional **`JUMP_ON_RC`** list.

**Every flow needs:** a **StartEvent**, an **AbortEvent**, and a **ScriptError** EndEvent (RC `5`). An
EndEvent is a `RETURN` with the RC it hands back to its caller.

## 3. Project layout & generation

```
Flow_PROJECT_<PROFILE>_SELF/
  src/<custom-feature>/[<dep-feature>/]<Name>.wdw     ← SOURCE (XMI diagram you edit)
  src-gen/<custom-feature>/.../<Name>.rc              ← GENERATED step table, off-limits
  docImages/.../<Name>.png                            ← GENERATED diagram, off-limits
```

**`.wdw` → `.rc` mapping** (each element → a `CCSTPTAB\<flow>\<step>` row group):
- `StartEvent` → `"CCSTPTAB\<flow>" "STEP_START" "<firstStep>"`; `AbortEvent` → `"STEP_ABORT" "..."`.
- `Activity` → `STEP_FUNC = <action>`, `STEP_PARAM = <parameter>`.
- `SubProcess` → `STEP_FUNC = CALL_SCRIPT`, `STEP_PARAM = <flowref>`.
- Conditional connections → one positional **`JUMP_ON_RC`** list (index = RC, empty = no transition).
A flow with **validation errors generates no `.rc`.** You author only the `.wdw`; the user handles rc.

## 4. Contexts, Metadata, naming

- **Flow Metadata (`.fmd`)** defines, per feature, the **Actions** available and each Action's **RCs**.
  An element can only use Actions reachable in the selected profile + flow type. If an Action/RC you
  need isn't there → add it in Flow Metadata first.
- **Contexts** let one flow behave differently per installed feature. A SubProcess can map a
  **different referenced flow per context** (`fileref`/`flowref`/`context` are aligned comma-lists),
  and the generator emits a **per-context `.rc`** (Default = full flow; each other context = a small
  `.rc` overriding just that subprocess/view). **Contexts are the override hinge** (§5A).
- **Naming:** `FX_<CODE>` = top-level customer transaction (carries `absFlowTopLevel="YES"`);
  `ST_<FEATURE>_<Name>` = reusable sub-flow (called via `CALL_SCRIPT`). An **override keeps the
  original name** with the project prefix inserted and lives under the custom feature (here `QT_…`).

## 5. Workflows

### 5A. Override an existing product flow (the canonical change)
You don't edit the product flow — you copy it and repoint the caller via a Context.
1. **Copy** the product flow into your custom feature: Navigator → right-click the product `.wdw` →
   **Copy file(s) to feature for override** → target your feature, **keeping the dependency** to the
   original feature. Name it with the project prefix, keeping the base name (e.g. `ST_BAS_X` →
   `QT_ST_BAS_X`).
2. **Make your change** inside the copied flow (add/rewire elements, swap a view key, etc.). Branch out
   for any new Property/Parameter/View Key/Text, then return.
3. **Repoint the caller:** open the product caller flow, add a **Context** for your feature (Flow
   Properties → Context tab → Add), then edit the **SubProcess** that called the original to reference
   **your** flow under that context.
4. **Save** (decline auto-layout). Generates your flow's `.rc` + a small context `.rc` for the caller.
5. *(cleanup)* Once fully overridden, **Restore from parent** on the product caller to drop any lingering
   context delta you no longer need.

> ✅ *Illustrative (this project):* `feature_base/MAIN.wdw` routes into `QT_` override flows, and a `QT_`
> flow chains to other `QT_` flows while delegating untouched logic to plain base flows (e.g.
> `QT_FX_PINCHG` calls base `ST_BAS_Authorization` and `ST_BAS_TransactionEndHost`).

### 5B. Create a new flow
1. **New > Flow Diagram** in your feature. Name it (`FX_<CODE>` or `ST_<FEATURE>_<Name>`), pick the
   **seed element** type (DialogActivity / Activity / SubProcess) and set the **Abort RC = 5**
   (ScriptError). You get StartEvent + seed + ScriptError EndEvent.
2. **Build out:** add elements (Activities, DialogActivities, Subprocesses, Gateways), add the
   EndEvents you need (`result` = the RC returned to the caller), and **connect every RC** to a target.
   Branch out for each missing dependency (view key, property, parameter, action, sub-flow), then return.
3. **Wire it in:** override the product caller and add a **SubProcess** that calls your new flow (5A),
   or (for a new transaction `FX_`) hook it into the customer-function menu flow.
4. **Save** (decline auto-layout).

### 5C. Modify a flow you own
Open it, add/rewire elements, ensure every RC has a target, branch out for dependencies, save.

## 6. Branches (this skill is the spine → it calls the others)

```
Flow
 ├─ DialogActivity needs a View Key       → [Screen skill](../screen-viewkey/SKILL.md), return
 ├─ Gateway check / SET_PROPERTY needs a Property → [Property skill](../property/SKILL.md), return
 ├─ step needs a Parameter (TRANSACTION\…) → [Parameter skill](../parameter/SKILL.md), return
 ├─ a message/label                         → [Text skill](../text/SKILL.md), return
 ├─ an Action/RC missing from Metadata      → [Flow Metadata](../flow-metadata/SKILL.md) (add it), return
 ├─ host authorization (opcode/next-state/mapping) → [NDC-Transaction OpCode](../ndc-transaction-opcode/SKILL.md), return
 └─ step must log to the journal (BAS_WRITE_JOURNAL + ID) → [Journal skill](../journal/SKILL.md), return
```

## 7. Validation checklist (a flow with errors generates no rc)

- [ ] Working only in the custom feature / `_SELF` layer; product `.wdw` untouched.
- [ ] Exactly one **StartEvent**; an **AbortEvent**; a **ScriptError** EndEvent (RC 5). Timer⇄Terminate
      coexist if used.
- [ ] **Every RC of every element is connected** to a target; no unreachable/dead elements.
- [ ] Each element's **Action** exists in the reachable Metadata; conditional RCs are valid for the
      source; Subprocess references resolve and are **resynchronized** if the referenced flow changed.
- [ ] DialogActivity view keys exist (branched to Screen); the Default context is covered.
- [ ] Override keeps the original name + prefix, lives in the correct dependency folder, and the caller
      is repointed via a Context.
- [ ] **Did not auto-layout**; did not edit/generate/run any `.rc`; touched nothing in `src-gen/` or
      `docImages/`.

## 8. Source-file shape (reference — author in the editor, not by hand-writing XML)

`.wdw` is an XMI diagram; you normally build it in the Flow editor. The element shapes (verified):
```xml
<flow:Flow name="<NAME>" briefDescription="..." fullDescription="..." absFlowTopLevel="YES">
  <elements xsi:type="flow:StartEvent" name="StartEvent"/>
  <elements xsi:type="flow:AbortEvent" name="AbortEvent"/>
  <elements xsi:type="flow:EndEvent" name="ScriptError" result="5"/>
  <elements xsi:type="flow:EndEvent" name="FunctionSuccessful" result="0"/>
  <elements xsi:type="flow:Activity" name="SetPhase" action="SET_PROPERTY" parameter="<PROP>,<VAL>"/>
  <elements xsi:type="flow:DialogActivity" name="ShowX" action="DISPLAY_VIEW">
    <contextViewKeys viewKey="<VIEWKEY>" parameter="" context="Default"/>
  </elements>
  <elements xsi:type="flow:SubProcess" name="CallX" fileref="<feature>\<Flow>.wdw" flowref="<Flow>" context="Default">
    <returncodes name="0" description="..."/> <returncodes name="5" description="ScriptError"/>
  </elements>
</flow:Flow>
```
Generated `.rc` (per element): `"CCSTPTAB\<flow>" "STEP_START" "<first>"`, `"...\<step>" "STEP_FUNC"
"<action|CALL_SCRIPT>"`, `"...\<step>" "STEP_PARAM" "<param|flowref>"`, `"...\<step>" "JUMP_ON_RC"
"<target0,target1,...>"`.

## 9. Reusing this skill in a NEW project

A new project has only the **default VCP base** — the AMB/`QT_` flows above don't exist there.
1. Substitute the profile/feature names and the project **prefix**.
2. Override product flows into your own feature (5A); create new `FX_`/`ST_` flows (5B).
3. Element types, RC/JUMP_ON_RC generation, contexts, and override rules are identical.

Runtime needs: `Readme.md` (rules) + this skill + the companion skills it branches into (Property,
Parameter, and — once built — Screen, Text). No General Documentation travels.
