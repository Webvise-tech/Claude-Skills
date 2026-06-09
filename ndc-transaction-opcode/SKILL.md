---
name: NDC-Transaction OpCode
description: >
  Configure a complete NDC host-protocol transaction in VCP-Pro: Function Selection Code
  (NDC Metadata) + OpCode buffer + Next State return-code mapping + response Mapping.
  Use when a bank provides a transaction with its opcode(s), next state(s) and a
  request/response trace and you must implement (or override) it in the NDC HP project.
  General / reusable across projects.
---

# NDC-Transaction OpCode

> **Read [Readme.md](../vcp-start/SKILL.md) first.** This skill obeys the golden rules: never edit the
> original VCP base — override into the project's custom feature (`QT_`/`feature_qt_base` in this
> workspace, the equivalent custom feature in a new project); never touch, generate, or run any
> `.rc`; edit only the source files. The `*-gen/` folders are generated output — off-limits.

## 0. Intake — ask these questions BEFORE building anything

Do not create or edit any file until you have the answers below. **Never assume or invent inputs.** If
the user says "do whatever is needed" without giving the data, **ask for it.** Ask only what's missing
(if the user already provided some, don't re-ask).

**Always ask:**
1. **Transaction name + Function Selection Code (FSC)** — e.g. "Balance Inquiry", `BI`. Is the FSC
   **new** (not yet in NDC Metadata) or existing?
2. **Message id** — the NDC message/event (e.g. `TDR_AA` Authorization Request, `TDR_CV` Card
   Validation, `TDR_PC` Invalid PIN…). Like the FSC, it comes from **NDC Metadata** and can be
   **created** there. Ask: which message id, and is it **new** (not in the catalog) or existing?
   (Usually `TDR_AA` for a normal authorization — but confirm, don't assume.)
3. **OpCode buffer(s)** — the 8-char opcode string(s) sent in the request (e.g. `F ADI   `,
   `FDADI   `), and the **situation** that selects each (the layout keyword values: language, receipt,
   phase, card group, …).
4. **Next state(s)** the host returns and the **return code** each should map to (and whether there is
   an **interactive** reply with no state). 
5. **Request/Response trace** — the raw NDC `11`/`4` messages. Required to confirm next states and
   (if mapping) to place coordinates. **If not provided, ask the user to supply it.**
6. **Mapping needed? (ALWAYS ASK)** — "Do we need a **mapping** for this transaction, yes or no?"
   - If **no** → skip Part 4 entirely.
   - If **yes** → ask: **"What must be displayed/extracted from the response?"** (e.g. balance amount,
     account number, receipt text) and ensure the **request/response trace** is provided.
7. **Target project context** — the profile/feature to write into and the project's **property prefix**
   (the new project's equivalent of `QT_` / `feature_qt_base`).
8. **New properties/parameters?** — if any opcode keyword or mapping target needs a property/parameter
   that doesn't exist, note it and branch to the **Property** / **Parameter** skill (or flag it if that
   skill isn't available yet).

> Once the answers are in, proceed: Metadata → OpCode → Next State → (Mapping only if confirmed).

## 1. What this skill covers

When a bank onboards a new project they hand you, **per transaction**, four things:

| Bank gives you | VCP-Pro tool that consumes it | Source file |
|---|---|---|
| Transaction type (e.g. *Balance Inquiry*) + its **Function Selection Code** (2 letters, e.g. `BI`) | **NDC Metadata** | `config.xdcdata` |
| **OpCode** buffer(s) sent in the request (8 chars, e.g. `F ADI   `, `FDADI   `) | **NDC OpCode** | `*.opcode` (+ `config.ockey`) |
| **Next State**(s) the host returns (e.g. `183`, `736`) | **NDC Next State** | `config.nextstate` |
| **Request/Response trace** (what to read from the reply: balance, account, receipt…) | **NDC Mapping** | `*.mapping` |

This skill builds (or overrides) **all four together**, because the bank's data is delivered together. They all live in **one shared NDC project** (one per profile).

> **Worked example used throughout:** National Islamic Bank Balance Inquiry. Request opcode `F ADI`
> → host next state `183`; request opcode `FDADI` → host next state `736` (the reply carrying the
> printed balance). FSC = `BI`, message id = `TDR_AA`. The finished artifacts already exist in this
> workspace under `WorkSpace/ws/NDCHP_PROJECT_PRJ_SELF/` and are referenced below as concrete models.
>
> ⚠️ **These `QT_` / `feature_qt_base` example files belong to the ORIGINAL project (AMB) — they do
> NOT ship with this skill.** A new project's workspace contains only the **default VCP base**. There
> you create *your own* override using *your* project's prefix and custom feature (the equivalent of
> `QT_` / `feature_qt_base`). Treat every `QT_`/`feature_qt_base`/`PRJ_SELF` path below as an
> illustrative model of the file *format and structure*, not as a file you will find or copy.
>
> **To use this skill, a new project needs:** this `Readme.md` (shared rules) + this skill + its
> companion skills it branches into (**Property**, **Parameter**). Nothing else — not the General
> Documentation.

## 2. Project layout (the NDC HP project)

All NDC tools share **one** project per profile. The override/customization copy is
`NDCHP_PROJECT_*_SELF`. Each tool has a **source** folder and a generated `-gen` folder:

```
NDCHP_PROJECT_<PROFILE>_SELF/
  opcode/<feature>/        config.ockey          (keyword definitions — ONE per feature)
                           transaction.opcode    (transaction groups + opcodes)
  opcode-gen/<feature>/    transaction.rc        ← GENERATED, do not touch
  nextstate/<feature>/     config.nextstate      (next-state → return-code map)
  nextstate-gen/<feature>/ config.rc             ← GENERATED, do not touch
  mapping/<feature>/       <Name>.mapping        (response → property extraction)
  mapping-gen/<feature>/   <Name>.rc             ← GENERATED, do not touch
```

`<feature>` = the custom feature you override into (here `feature_qt_base`). The **NDC Metadata**
catalog lives in a separate project: `NDCMetaDataHP_PROJECT` (`config.xdcdata`). One metadata
project per workspace; if it is not overridden, FSCs/message ids are inherited from the base.

## 3. Orchestration order (the skill tree)

Do the four parts **in this order** — each depends on the previous. Branch out to sibling skills
where noted, then return (per the [Readme.md](../vcp-start/SKILL.md) tree model).

```
1. NDC Metadata   — ensure the Function Selection Code (+ message id) exists.
                    └─ if a NEW transaction type → add the FSC here first.
2. OpCode         — define the transaction group (msgId+FSC), layout, buffers, and the opcode rows.
                    ├─ keywords reference Properties  → branch to [Property skill](../property/SKILL.md), return
                    └─ keywords reference Parameters   → branch to [Parameter skill](../parameter/SKILL.md), return
3. Next State     — map each host next state → transaction-framework return code.
4. Mapping        — extract fields from the host response trace into Properties.
                    └─ target properties must exist → branch to [Property skill](../property/SKILL.md), return
```

Then the user generates and runs the `.rc` themselves — **you stop at the source files.**

> 🔁 **After authoring any opcode or next state, sync the host simulator** → branch to the
> **[NDC-SIM skill](../ndc-sim/SKILL.md)** and add/update the matching `:FUNC_TABLE` line in
> `ndc-sim.ini` so the transaction can be tested on the VM. (The simulator is a test artifact you edit
> directly — not subject to the `.rc` rules.)

---

## 4. Part 1 — NDC Metadata (Function Selection Code)

**Goal:** guarantee the transaction's **FSC** and **message id** exist in the catalog
(`config.xdcdata`). Everything downstream selects from this catalog.

- **FSC** = a short capital-letter code naming a real-world operation. Built-ins include
  `GA` (Cash Out), `GB` (Fast Cash), `BI` (Balance), `CH` (Pin Change), `KA` (Account Information),
  `CI` (Cash Deposit), `PV` (PIN Verify), `PC` (Pin Check)…
- **Message id** = the NDC message, e.g. `TDR_AA` (Authorization Request), `TDR_PC`
  (Invalid PIN Notification), `TDR_CV` (Card Validation)…

**Both FSC and message id are defined here and both can be created here.** Decide independently for
each whether it already exists or is new:
- FSC reuses an existing code (e.g. `BI`) → nothing to do (inherited from base). New transaction type
  with a new FSC → **add the FSC** before OpCode/NextState/Mapping.
- Message id reuses an existing one (commonly `TDR_AA`) → nothing to do. The bank's protocol needs a
  message id not in the catalog → **add the message id** here too, the same way.

**How to add (in the NDC Metadata editor, `config.xdcdata`):** define the entry with its keyword and
description:
```
functionSelectionCode  code <CODE> { description "<human label>" }    // e.g. code DN  { description "Donation" }
messageId              id   <ID>   { description "<message content>" } // e.g. id   TDR_XX { description "..." } — create when the protocol needs a new one
```
Override rule: to override a parent entry, re-declare the same `code`/`id` with a new description
(content assist `Ctrl+Space` copies the parent entry in). `Restore from parent` discards your copy.

> ✅ Balance Inquiry: `BI` and `TDR_AA` both already exist → **skip**. You only edit metadata when the
> FSC **or** the message id is brand-new.

---

## 5. Part 2 — NDC OpCode (the request buffer)

**Goal:** map the ATM's current situation → the **8-character opcode buffer** to send. Two source
files compile to `opcode-gen/.../transaction.rc` (generated, off-limits):

### 5a. Keywords — `config.ockey` (one per feature)
A keyword turns a runtime value into a token used in the opcode "layout". Three types:
- **PropertyKeyword** — `name` + a property `feature` (e.g. `LANGUAGE` → `CCTAFW_PROP_LANGUAGE_ISO`).
- **ParameterKeyword** — a registry parameter `name,SECTION`.
- **DataContainerKeyword** — `DC name:field:index`.

Optional **conditions** map a raw value to a **fillword** token:
```
operator (== or !=) + operand + fillword
```
e.g. `RECEIPT` = property `CCTAFW_PROP_RECEIPT_OPTION`, condition `!= 0 → RCT`. So "receipt
requested" becomes the token `RCT` in the layout. Generated form:
`"<KW>" "PROPERTY;CCTAFW_PROP_RECEIPT_OPTION;!=0,RCT"`.

> **Branch out:** every property/parameter a keyword references **must exist**. If not, go to the
> **[Property skill](../property/SKILL.md)** / **[Parameter skill](../parameter/SKILL.md)**, create it, then return. (Custom props like
> `QT_HOST_TRANSACTION_PHASE`, `QT_DEFAULT_CARD_TABLE_CONSUMER_GROUP_LEVEL` are project-owned.)

### 5b. Transactions — `*.opcode`
Model is a 3-level tree:
```
Transaction Group  =  messageId (TDR_AA)  +  functionSelectionCode (BI)
 ├─ Layout          =  ordered keyword list           → LANGUAGE.RECEIPT.HOSTTRANSACTIONPHASE.CARDTABLEGROUP
 ├─ Default Buffers =  buffers to send (chars below)  → 2,A,B,C,E,O,P
 └─ Transactions    =  one row per situation:
        mapping (a value per layout keyword)  +  opcode (8 chars)  +  buffers
```
**Buffer characters:** `1/2/3`=track 1/2/3, `A`=amount, `B`/`C`=general, `E`=EMV, `O`=opcode,
`P`=PIN, `U`/`V`=customer PIN. `buffersNotation="Extend"` adds to the default set instead of
overwriting it.

**Opcode field:** exactly **8** characters — capital letters and spaces (e.g. `F ADI   `, `FDADI   `).

**Steps to add a transaction group:**
1. In the OpCode editor, create a **Transaction Group**; pick **Message Id** + **Function Selection
   Code** from the metadata combos (Part 1).
2. Define the **Layout** (ordered keywords from `config.ockey`).
3. Set **Default Buffers**.
4. Add one **Transaction** per situation: fill the **mapping** value for each layout keyword, type the
   **opcode**, and adjust **buffers** if this row differs from the default.
5. Save → `transaction.rc` regenerates (you do not run it).

> ✅ Balance Inquiry (`BI`) — *original-project example (AMB `transaction.opcode`; not present in a new
> project)*: layout `LANGUAGE.RECEIPT.HOSTTRANSACTIONPHASE.CARDTABLEGROUP`; e.g.
> `EN-US . RCT . FINALIZE . INSTITUTE_OWN → "FDADI   "` and
> `EN-US .     . OAR      . INSTITUTE_OWN → "F ADI   "`. Generated key/value in `transaction.rc`:
> `"…\TDR_AA_BI" "EN-US.RCT.FINALIZE.INSTITUTE_OWN" "FDADI   "`.

> **dynopcode note:** since v3.0 a `.dynopcode` file may replace `.opcode` (layout must be exactly 8
> keywords). If a `.dynopcode` exists in the feature, the `.opcode`'s rc is **not** generated.

---

## 6. Part 3 — NDC Next State (host reply → return code)

**Goal:** for each **next state** number the host can return for this transaction, define the
**return code** that drives VCP-Pro OP. Source `config.nextstate` → `nextstate-gen/config.rc`.

Model:
```
transactionGroup (symbol = FSC, e.g. BI)  +  messageId (TDR_AA)
 └─ nextStates:
      code "<state>"   response returnCode "<rc>"     // numeric host state → rc
      interactive=true response returnCode "<rc>"     // host reply with NO state → token "ITR"
 deletePreviousConfiguration="true"  → emits the "-dk" reset marker
```
Common return codes (from metadata): `0` = PROCEED_NEXT (happy), `1` = CANCEL_TA,
`2` = RESUBMIT_PIN, `7` = RESUBMIT_AUTHORIZATION… An **interactive** response (no state/function id)
generates the literal token `ITR`.

**Steps:**
1. In the Next State editor, create a **Transaction Group**; pick **FSC** + **Message Id**.
2. Add a **Next State** per host state code; set its **Return Code** (and properties / function ids
   if the host sends them).
3. Add one **Interactive** entry if the host can reply without a state.
4. Save → `config.rc` regenerates.

> ✅ Balance Inquiry — *original-project example (AMB `config.nextstate`)*: the `BI` group lists states
> `617`, `183`, `736` → return code `0`, and `094` → `1`.
> Generated: `"…\TRANSACTIONREPLY\TDR_AA_BI" "183" "0"` and `"… " "736" "0"`. This is exactly the
> bank trace: `F ADI`→`183`, `FDADI`→`736`, both "proceed".

---

## 7. Part 4 — NDC Mapping (read data out of the response) — *CONDITIONAL*

> ⚠️ **Optional step.** Only do this if the Intake (§0, Q6) confirmed a mapping is needed. If the user
> said no mapping, **skip this part**. If yes, you must have (a) the list of fields to display/extract
> and (b) the request/response **trace** — if either is missing, ask for it before proceeding.

**Goal:** extract fields from the host **response** (screen data / print data / journal) into
VCP-Pro properties — e.g. the balance amount and account number to display or print. Source
`*.mapping` → `mapping-gen/<Name>.rc`.

Model (per transaction, keyed by **selectionCode = FSC** and **next state**):
```
transaction "<Name>" alias "<Alias>" { selectionCode "BI"
  next "<state>" {                         // e.g. 736
    functionIds "<any>" {
      print  { key "*" { journal { mapping { … } } } }   // print/journal data
      screen { key "*" { page "<any>" { mapping { … } } } } // screen data
    }
  }
}
```
Inside a **mapping** you place **extraction shapes** that address the host buffer and bind a
**property**:
- **rectangle ( col,row ) -> ( col,row )** — a screen/print region (NDC virtual-screen coordinates).
- **segment ( start, len )** — a screen-data segment.
- **position / list item / text(regex|wildcard)** — point, indexed list, or free-text (regex:
  `#`→digit, `*`→one-or-more, `?`→one char).
- **propertyset** — mapping-level props, e.g. `CCTAFW_PROP_DISPLAY_DIALOG_NAME=balshowdata.htm;`.
- **trace { request … response … }** — paste the **real bank request/response sample** here; the
  tool uses it to preview the screen/print grid so you can draw the rectangles against actual data.
  This is where the bank's trace goes.

**Steps:**
1. Create/open the `.mapping` file. Create a **Transaction** (Name + alias + **selectionCode** = FSC).
2. Add a **next** node per response state (e.g. `736`, `617`).
3. Under `screen`/`print`, define the **mapping**; import the bank **trace** (request+response) so the
   preview renders.
4. Draw **rectangle/segment/...** shapes over the fields and assign each a **property** (branch to
   **[Property skill](../property/SKILL.md)** to create any missing target property, then return).
5. Save → `<Name>.rc` regenerates.

> ✅ Balance Inquiry — *original-project example (AMB `AMBmapping.mapping`)*:
> `selectionCode "BI"`, `next "736"` extracts the printed balance into `QT_BALANCE_ACCOUNT_NB` and the
> screen variables `CCHPFW_PROP_DISPLAY_VARIABLE[0/1]`, with the actual `DFADI` request and the
> `4…736…` response captured in the `trace` block. Generated rows land under
> `"PCEFLEXDCPAR\NDCMAPPING\DEFAULT\<mappingName>"` with fields `NAME/ALIAS/FSC/NEXT STATE/TYPE
> (PRINT|SCREEN)/...` and `DEFINITION NN` blocks (`TYPE RECTANGLE`, `ROW_TOP_LEFT`, `PROPERTY`, …).

---

## 8. From bank data → which part (quick router)

Given the bank's hand-off for one transaction:
- The **transaction name + 2-letter code** → Part 1 (FSC in metadata; add only if new).
- Each **opcode string** (in the `11`/request message) → Part 2 (an opcode row in the `BI`/FSC group).
- Each **next state number** (in the `4`/response message) → Part 3 (state → return code).
- The **fields to read from the response** (balance, account, receipt text) → Part 4 (mapping shapes).

Reading the trace: `\1c` = field separator (FS), `\1d` = group separator (GS), `\1b` = ESC. In the
request `11` message the opcode sits in its field (`…\1c\1cFDADI   \1c…`); in the response `4`
message the next state is an early field (`…\1c\1c736\1c…`).

## 9. Override & scope rules (every part)

- Work only in the **`_SELF`** project, custom feature (`feature_qt_base` here / the project's custom
  feature elsewhere). Never edit base files.
- Inherited file shows a marker; **open it and save** to override at the current level, or use
  **Copy file(s) to feature for override** / **Override file(s)** from the Tooling Navigator.
- **Restore from parent** discards your override and falls back to base.
- `deletePreviousConfiguration` (OpCode group / NextState group) emits the `"" "" "-dk"` reset line in
  the generated rc so parent/other-feature config does not interfere.

## 10. Validation checklist (before declaring done)

- [ ] FSC + message id exist in NDC Metadata (Part 1); each group's (FSC, msgId) pair is unique.
- [ ] Every opcode is exactly 8 chars; every layout keyword exists in `config.ockey`; referenced
      properties/parameters exist (branched to their skills).
- [ ] Each host next state from the trace has a Next State entry with a return code; interactive
      handled if applicable.
- [ ] Mapping covers each response state; shapes bind to existing properties; the bank trace is
      embedded so coordinates are real.
- [ ] A model with validation errors generates **no** rc — resolve all error markers.
- [ ] You did **not** edit, generate, or run any `.rc`, and touched nothing in `*-gen/`.

## 11. Reusing this skill in a NEW project

This skill is general. **A new project has only the default VCP workspace — the AMB/`QT_` files above
do not exist there.** You author your own from the templates in §12. Steps:
1. Substitute the **profile/feature names**: `NDCHP_PROJECT_<PROFILE>_SELF` and the project's own
   custom feature (the new project's equivalent of `feature_qt_base` — pick the project's prefix).
2. Substitute the project **property prefix** (here `QT_`) with the new project's prefix.
3. Add any **new FSCs** the bank uses in NDC Metadata first, then OpCode → NextState → Mapping.
4. Everything else (file formats, generated-rc structure, override rules) is identical.

Companion skills required at runtime: **Property** and **Parameter** (this skill branches into them);
plus the shared `Readme.md` rules. No General Documentation needed.

## 12. Source-file templates (copy and adapt — no AMB files required)

Genericized skeletons of the four source files. Replace `<...>` placeholders. These let you author in
a new project with only the default workspace present.

**`config.ockey`** (keyword definitions — one per feature):
```xml
<?xml version="1.0" encoding="ASCII"?>
<xmi:XMI xmi:version="2.0" xmlns:xmi="http://www.omg.org/XMI" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:OpCodeBase="http://www.wincornixdorf.com/tools/ndc/opcode">
  <OpCodeBase:KeywordMapping>
    <keywords xsi:type="OpCodeBase:PropertyKeyword" name="<KW>" feature="<PROPERTY_NAME>"/>
    <keywords xsi:type="OpCodeBase:PropertyKeyword" name="<KW2>" feature="<PROPERTY_NAME2>">
      <conditions> <operator symbol="!="/> <operand value="0"/> <fillword name="<TOKEN>"/> </conditions>
    </keywords>
    <toolingVersion modelVersion="1.00" toolVersion="3.2.2.3"/>
  </OpCodeBase:KeywordMapping>
</xmi:XMI>
```

**`*.opcode`** (transaction groups + opcode rows):
```xml
<?xml version="1.0" encoding="ASCII"?>
<OpCodeMapping:OpCodeMapping xmi:version="2.0" xmlns:xmi="http://www.omg.org/XMI" xmlns:OpCodeMapping="http://www.wincornixdorf.com/tools/ndc/opcode/mapping" deletePreviousConfiguration="true">
  <toolingVersion modelVersion="1.00" toolVersion="3.2.2.3"/>
  <transactionGroups>
    <messageId name="TDR_AA"/>
    <functionSelectionCode codeLabel="<FSC>"/>          <!-- e.g. BI -->
    <layout> <keywords name="<KW>"/> <keywords name="<KW2>"/> </layout>
    <defaultBuffers buffer2="true" bufferA="true" bufferO="true"/>
    <transactions opcode="<8-CHAR OPCODE>">             <!-- e.g. "FDADI   " -->
      <mapping value="<VAL>"  keyword="//@transactionGroups.0/@layout/@keywords.0"/>
      <mapping value="<VAL2>" keyword="//@transactionGroups.0/@layout/@keywords.1"/>
      <buffers buffer2="true" bufferA="true" bufferO="true"/>
    </transactions>
  </transactionGroups>
</OpCodeMapping:OpCodeMapping>
```

**`config.nextstate`** (host reply state → return code):
```xml
<?xml version="1.0" encoding="ASCII"?>
<NextState:NextStateConfiguration xmi:version="2.0" xmlns:xmi="http://www.omg.org/XMI" xmlns:NextState="http://www.wincornixdorf.com/tools/ndc/nextstate">
  <transactionGroupConfigurations deletePreviousConfiguration="true">
    <transactionGroup symbol="<FSC>"/>                  <!-- e.g. BI -->
    <nextStates code="<STATE>"> <response/> </nextStates>            <!-- returnCode omitted = 0 -->
    <nextStates code="<STATE2>"> <response returnCode="1"/> </nextStates>
    <nextStates interactive="true"> <response returnCode="7"/> </nextStates>  <!-- optional; emits ITR -->
    <messageId name="TDR_AA"/>
  </transactionGroupConfigurations>
  <toolingVersion modelVersion="2.00" toolVersion="3.2.2.3"/>
  <modelVersion useInteractiveAttribute="true"/>
</NextState:NextStateConfiguration>
```

**`*.mapping`** (extract response fields → properties; DSL syntax):
```
transaction "<Name>" alias "<Alias>" {
  mainTransactionName ""
  selectionCode "<FSC>"                                 // e.g. BI
  next "<STATE>" {                                      // e.g. 736
    functionIds "<any>" {
      screen { key "*" { page "<any>" {
        mapping {
          propertyset "<PROP=val;>"                     // optional, e.g. CCTAFW_PROP_DISPLAY_DIALOG_NAME=balshowdata.htm;
          rectangle ( <colTL> , <rowTL> ) -> ( <colBR> , <rowBR> ) { property "<TARGET_PROPERTY>" }
          trace {                                        // paste the real bank sample here
            request  "<NDC 11 request with the opcode>"
            response "<NDC 4 response with the next state>"
          }
        }
      } } }
    }
  }
}
ToolingVersion { modelVersion "1.20" toolVersion "3.2.2.3" }
```
