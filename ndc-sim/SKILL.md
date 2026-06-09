---
name: NDC-SIM (Host Simulator)
description: >
  Maintain ndc-sim.ini — the NDC host SIMULATOR used to TEST the project on the VM. NOT from the
  product documentation; a testing artifact, 100% compatible with the AMB project. Its :FUNC_TABLE
  maps each request OpCode-Buffer → the Next State / screen / function-id / receipt the simulated host
  replies. RULE: every time an OpCode or Next State is created/changed in the NDC project, add/sync the
  matching :FUNC_TABLE line here so the simulator can drive the transaction. General / reusable.
---

# NDC-SIM (Host Simulator)

> This is a **testing** file, not a configuration tool. **It is NOT subject to the override / `.rc`
> golden rules** — `ndc-sim.ini` is hand-edited directly (it is not generated and not part of the
> registry pipeline). On the VM it lives at `C:\VCP-Pro\Base\ndc-sim.ini`. The copy in this repo
> (`NDC-SIM.INI`) is **100% compatible with the AMB project**.
>
> ⚠️ **Encoding:** the file is **ISO-8859 / Latin-1 with CRLF line endings**. **Preserve** that when
> editing (don't convert to UTF-8/LF). Tools may flag it "binary" — use text mode (`grep -a`).

## 0. Intake — ask before editing

1. **What changed in the project?** A new/changed **OpCode**, **Next State**, screen, or receipt? Get
   the exact values from the NDC project (`opcode/…/transaction.opcode`, `nextstate/…/config.nextstate`,
   `mapping/…`).
2. **What should the simulated host do** for that opcode — which **Next State** to reply, which
   **screen** to show, which **receipt** to print (if any), and the **function-id**?
3. If unsure of the screen/receipt/function-id, **ask** — don't guess values that break the test.

## 1. What this file is

`ndc-sim.ini` makes a PC act as the **NDC host** so you can run transactions on the VM without a real
host. When the client sends a **Transaction Request** with an **OpCode-Buffer**, the simulator looks it
up in **`:FUNC_TABLE`** and replies with the **Next State** (+ screen, function-id, print data) on that
line. So the simulator is the **mirror image of the project's OpCode + Next State config** — they must
stay in sync, which is the whole point of this skill.

## 2. The `:FUNC_TABLE` line format (the core)

Each non-comment line (a `;` at column 0 = comment/disabled) is 6 comma-separated columns:

```
<OpCode-Buffer> , <NextState> , <Screen>:<ScrUpd> , <FunctionID> , <PrintData> , <Description>
```

| Column | Meaning |
|---|---|
| **OpCode-Buffer** | the received 8-char opcode (matches the project's opcode). **`?`** = any char (wildcard). **First matching line wins.** |
| **NextState** | the next state sent back to the client — **must be a Next State defined in the project's `config.nextstate`** for that FSC (e.g. `183`, `736`). Empty = no next state. |
| **Screen** : ScrUpd | screen number shown to the client; `:N` links to `:SCREEN_UPDN` (e.g. `076:2`). |
| **FunctionID** | APTRA function id (e.g. `5`, `2`, `1`). `-` = host-reply **timeout**. **`i:N`** = link to an interactive transaction `:INTER_TRANN`. `B:4000` = function + dispense buffer/amount. |
| **PrintData** | receipt to print: a number → `:RECEIPTn`; **`T8`** = `:RECEIPT8` (T=+1000) printed *combined* with what follows `;`; **`F`** = form feed; **`0`** = no print; `;` separates sequenced prints. Set receipt `-1` + next state `159` = host cancel retaining card. |
| **Description** | free-text hint (e.g. `BALANCE SAV`). |

**Real examples (your `;ELIAS` Balance lines):**
```
F ADI   , 183, 076:2 , 5        , T8;2    , BALANCE SAV
FDADI   , 736, 076:2 , 5        , T8;2
FFADI   , 736, 076:2 , 5        , 0
```
→ when the client sends opcode `FDADI`, the simulated host replies **next state 736**, screen 076
(update 2), function-id 5, printing `:RECEIPT8`+`:RECEIPT2`.

## 3. The other sections (reference)

Colon-prefixed sections (`:NAME` … `:END`):
- **:COMM_KEY** — communications key.
- **:EMV** — EMV reply data blocks (approval / decline / good-bad scripts / DCC).
- **:RECEIPTn** — print definitions. **First byte = printer flag** (`0` none, `1` journal, `2` receipt,
  `3` both, `4/5` PPD, `8` statement). `\1d` separates multiple contents; `\$n` = host field; ends `:END`.
- **:SCREEN_UPDn** — screen-update data referenced by the `Screen:N` column.
- **:INTER_TRANn** — interactive transactions referenced by `i:N` in the function-id column.
- **:CARD_TABLE / :ADMIN / :TAMPER_HANDLING / :EJU_NDC / :MSG_AFTER_TRAN_READY / :WITHDR_BASE /
  :CASSETTES / :HOPPERS / :DISPALGO** — device/admin simulation knobs. (The `:CASSETTES` list must stay
  consistent with the dispenser cassette inventory in **[CUINFO](../cuinfo/SKILL.md)** and the cassette
  Parameters.)
- **`X…` opcodes** in FUNC_TABLE (`XTRAN1`, `XADMIN`, `XUNKNOWN`, `XPINFAIL`…) = internal/continuation
  and error transactions (not bank opcodes).

## 4. THE RULE — keep the simulator in sync with the project

**Every time an OpCode or Next State is created or changed in the NDC project, update `ndc-sim.ini`:**
1. When the **[NDC-Transaction OpCode skill](../ndc-transaction-opcode/SKILL.md)** adds/changes an
   **opcode** (in `transaction.opcode`) → add a `:FUNC_TABLE` line whose **OpCode-Buffer** = that opcode
   (8 chars, exact spacing) and whose **NextState** = the state the host should reply (one of the
   project's `config.nextstate` codes for that FSC).
2. When a new **Next State** is added (in `config.nextstate`) → make sure some `:FUNC_TABLE` line
   actually **produces** it (so the flow's next-state handling can be exercised).
3. Set **Screen / FunctionID / PrintData** to match the transaction (screen the flow's DialogActivity
   shows; receipt the Form produces). Branch to those skills if you need the right values.
4. Keep the OpCode-Buffer **column-aligned to 8 chars** and preserve **CRLF/Latin-1**.
5. Mark your additions with a comment (the project convention is a `;ELIAS` marker above your block).

> You **edit this file directly** (it's a test artifact). Then the user runs the simulator on the VM —
> you don't run it.

## 5. Maintenance scan (run this to find skipped opcodes/next states)

Cross-reference the project against the simulator (handles the Latin-1/CRLF quirk):
```sh
# every project opcode → its NDC-SIM next state, or MISSING
LC_ALL=C tr -d '\r' < NDC-SIM.INI > /tmp/sim.txt
grep -oE 'opcode="[^"]*"' <transaction.opcode> | sed 's/opcode="//; s/"$//' | sort -u | while IFS= read -r op; do
  d=$(printf '%s' "$op" | sed 's/ *$//')
  h=$(LC_ALL=C grep -aE "^${d} *," /tmp/sim.txt)
  [ -n "$h" ] && echo "PRESENT $d -> $(printf '%s' "$h" | awk -F, '{print $2}' | tr -d ' ')" || echo "MISSING $d"
done
# and confirm every config.nextstate code is produced by at least one uncommented FUNC_TABLE line
```
Report every **MISSING** opcode and every project Next State not produced by any line, then add lines
for them (with the user's chosen screen/receipt/function-id).

## 6. Validation checklist

- [ ] OpCode-Buffer matches the project opcode **exactly** (8 chars incl. spaces); `?` wildcards used
      deliberately; first-match ordering correct.
- [ ] NextState is a code defined in the project's `config.nextstate` for that FSC.
- [ ] Screen / function-id / receipt are valid (sections exist; receipt flag correct).
- [ ] File kept **ISO-8859 + CRLF**; additions marked with a comment.
- [ ] Ran the §5 scan — no project opcode/next-state left unsimulated (or intentional gaps noted).

## 7. Reuse in a NEW project
This file is **AMB-specific** but the FUNC_TABLE format is generic. For a new project: keep the product
sections, and add a `:FUNC_TABLE` line per the project's opcodes/next states (from its NDC config).
Always run the §5 scan after changing the NDC OpCode/Next State config.
