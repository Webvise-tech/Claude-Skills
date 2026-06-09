---
name: CUINFO (Cash Unit Info — test cassettes)
description: >
  Maintain CUINFO.dat — the simulated ATM Cash Unit Info (physical cassette inventory) used to TEST
  dispense on the VM. NOT from the VCP documentation; a testing artifact configuring the cassettes from
  the host/device side. Each row = one cassette (currency, denomination, note counts, type, position).
  Keep it in sync with the cassette Parameters and the NDC-SIM :CASSETTES. General / reusable.
---

# CUINFO (Cash Unit Info — test cassettes)

> A **testing** file, not a configuration tool. **NOT subject to the override / `.rc` golden rules** —
> `CUINFO.dat` is hand-edited directly (it is the device/host simulator's cash-unit inventory, not part
> of the registry pipeline). Repo copy: `CUINFO.dat`; on the VM it lives in the VCP-Pro Base /
> device-simulator folder (alongside `ndc-sim.ini`, `idcu.dat`).
>
> ⚠️ **Encoding:** ASCII with **CRLF** line endings — preserve it when editing.

## 0. Intake — ask before editing

1. **What's changing?** The cassette **currency**, the **denomination** (note value), the **note
   counts** (loaded/remaining), the number of cassettes, or a cassette **type/position**?
2. **What should each cassette hold** for the test — currency, denomination, initial count?
3. Make sure it stays **consistent with** the real cassette **Parameters**
   (`PCEFLEXDCPAR\CASH_DISPENSER.CURRENCY_n` / `VALUE_n`) and the **NDC-SIM `:CASSETTES`** list.

## 1. What this file is

`CUINFO.dat` is the **Cash Unit Info** for the dispenser simulator: it tells the simulated ATM which
physical **cassettes** exist, their **currency**, **denomination**, **note counts**, status, and
**physical position**. It's how the **cassettes are configured from the host/device side for testing**
(the real app-side config is the Parameters; this is the device inventory the VM dispenses from).

## 2. File structure

Three parts (all CRLF):
1. A header of **`;`-comment lines** (a staircase) naming each column.
2. **One data row per cassette** (comma-separated, fixed columns).
3. Trailing settings: **`ExponentList=…`** and **`RetractAct=…`**.

### Columns (per cassette row) — in order
| # | Field | Meaning / example |
|---|---|---|
| 1 | `bStatus` | cassette status byte (e.g. `20`) |
| 2 | **`achCurrency[4]`** | **currency** — `IQD`, `USS`, or `***` (reject = no currency) |
| 3 | **`ulValues`** | **denomination / note value** (e.g. `10000`, `25000`, `50000`) |
| 4 | `ulInitialTotalInCassette` | notes loaded initially (e.g. `01000`) |
| 5 | `ulCurrentTotalRemainingInCassette` | notes currently remaining |
| 6 | `ulCurrentTotalDispensed` | total dispensed |
| 7 | `ulCurrentTotalDispensedToCustomers` | dispensed to customers |
| 8 | **`usNumber`** | **cassette number** (`1`–`n`) |
| 9 | `bSoftwareDeconfigured` | `0`/`1` |
| 10 | **`usType`** | cassette type — `2` = **reject**, `3` = **cash-out/dispense** |
| 11–14 | `bLowIndicator` `bAppLock` `bDevLock` `usStatus` | flags |
| 15–16 | `ulMinimum` `ulMaximum` | min / max capacity |
| 17 | `szUnitId` | logical unit id (e.g. `11101`) |
| 18–19 | `ulRetractedCount` `ulCashInCount` | retracted / cash-in counts |
| 20 | **`szPhysPositionName`** | **physical position** — `REJECT1`, `CASHOUT1`…`CASHOUT5` |
| 21 | `szExtraPhys` | extra physical info (usually empty) |

### Trailing settings
- **`ExponentList=DEM,-2:EUR,-2:IQD,-3`** — the **decimal exponent per currency** (negative = decimal
  places). `IQD,-3` = 3 decimals — **must match** `settings.language` `currFractionDigit="3"` and the
  currency you use.
- **`RetractAct=1`** — retract action.

### Real example (this project)
```
20,    ***   ,00000 ,00000 ,00000 ,00000 ,00000 ,6 ,0 ,2 ,0,0,0,0,0,00300,99999,1,0,REJECT1 ,
20,    IQD   ,10000 ,01000 ,01000 ,00000 ,00000 ,1 ,0 ,3 ,0,0,0,0,0,07000,11101,1,0,CASHOUT1 ,
20,    IQD   ,25000 ,01000 ,01000 ,00000 ,00000 ,2 ,0 ,3 ,0,0,0,0,0,07000,11102,1,0,CASHOUT2 ,
20,    IQD   ,50000 ,01000 ,01000 ,00000 ,00000 ,3 ,0 ,3 ,0,0,0,0,0,07000,11103,1,0,CASHOUT3 ,
20,    IQD   ,50000 ,01000 ,00986 ,00014 ,00014 ,4 ,0 ,3 ,0,0,0,0,0,07000,11104,1,0,CASHOUT4 ,
20,    USS   ,00001 ,01000 ,01000 ,00000 ,00000 ,5 ,0 ,3 ,0,0,0,0,0,07000,11105,1,0,CASHOUT5 ,
ExponentList=DEM,-2:EUR,-2:IQD,-3
RetractAct=1
```
→ a reject cassette (`***`, type 2, pos `REJECT1`) + five dispense cassettes (`IQD` denominations
10000/25000/50000/50000 and a `USS` cassette), each holding 1000 notes (cassette 4 has dispensed 14).

## 3. How to change cassettes/currency (for testing)

- **Change a cassette's currency** → edit column 2 (`achCurrency`) on that row, and ensure the currency
  has an entry in **`ExponentList`** (with the right decimal exponent).
- **Change a denomination** → edit column 3 (`ulValues`).
- **Reload / set note counts** → columns 4–5 (initial / remaining).
- **Add a cassette** → add a row with the next `usNumber`, type `3`, a `CASHOUTn` position, and counts.
- Keep the reject cassette (`***`, type `2`, `REJECT1`).

## 4. THE SYNC RULE (keep the three views consistent)

When you change cassettes/currency for testing, update **all three** so the test is coherent:
1. **CUINFO.dat** (this file) — the device cassette inventory (currency, denomination, counts).
2. **Cassette Parameters** — `PCEFLEXDCPAR\CASH_DISPENSER.CURRENCY_n` / `VALUE_n` (the app/host config)
   → [Parameter skill](../parameter/SKILL.md).
3. **NDC-SIM `:CASSETTES`** — the simulator's cassette list → [NDC-SIM skill](../ndc-sim/SKILL.md).
4. Currency decimals must agree across **`ExponentList` (IQD,-3)**, `settings.language`
   (`currFractionDigit`), and the currency Parameters.

> Like NDC-SIM, you **edit this file directly** (test artifact); the user runs the VM. Preserve
> **ASCII + CRLF** and the column layout.

## 5. Validation checklist

- [ ] One row per physical cassette; a **reject** cassette present (`***`, type `2`, `REJECT1`).
- [ ] Currencies used appear in **`ExponentList`** with the correct exponent (e.g. `IQD,-3`).
- [ ] Denominations/counts are sensible; `usNumber` and `szPhysPositionName` unique per cassette.
- [ ] Consistent with the cassette **Parameters** and **NDC-SIM `:CASSETTES`** (§4).
- [ ] File kept **ASCII + CRLF**, columns aligned.

## 6. Reuse in a NEW project
The format is generic; the values are project-specific. For a new project, set one row per cassette
(currency + denomination + counts + position), add each currency to `ExponentList`, and keep it in sync
with that project's cassette Parameters and NDC-SIM `:CASSETTES`.
