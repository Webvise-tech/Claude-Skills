# VCP-Pro Skills

A set of **Claude Code Agent Skills** for customizing the **VCP-Pro** (Diebold Nixdorf ATM) tooling.
Each skill is a folder with a `SKILL.md`; together they cover the full transaction-customization chain
plus the host/test artifacts, and they cross-reference each other as a tree.

> **Start with [`vcp-start`](vcp-start/SKILL.md)** — the governing rules, the project-kickoff protocol,
> and the index of every skill. Claude loads it first on any VCP task.

## Skills in this repo

| Skill | What it owns |
|---|---|
| [`vcp-start`](vcp-start/SKILL.md) | **Read first.** Golden rules, kickoff protocol, skill index/tree |
| [`flow`](flow/SKILL.md) | Transaction flows (`.wdw` → `CCSTPTAB` `.rc`) — the spine/root |
| [`flow-metadata`](flow-metadata/SKILL.md) | The Actions catalog (`.fmd`) a flow may use |
| [`parameter`](parameter/SKILL.md) | Registry parameters (`.metadata` + `.parameter`) |
| [`property`](property/SKILL.md) | Runtime properties (`.props`, Data Dictionary) |
| [`screen-viewkey`](screen-viewkey/SKILL.md) | Screens / view keys (`.dialog` + `.htmldef`) |
| [`text`](text/SKILL.md) | Localized texts + adding languages (`.textconfig`) |
| [`form`](form/SKILL.md) | Receipts/forms — XFS + Dynamic, nested (`.form`/`.flc`) |
| [`card`](card/SKILL.md) | Card classes/tables (`.ccdef` → `CardTables.rc`) |
| [`ndc-transaction-opcode`](ndc-transaction-opcode/SKILL.md) | NDC host transaction: FSC + OpCode + Next State + Mapping |
| [`journal`](journal/SKILL.md) | Electronic Journal audit/protocol log (`.journal`/`.jourtype`) |
| [`ndc-sim`](ndc-sim/SKILL.md) | `ndc-sim.ini` host **simulator** for testing (incl. `NDC-SIM.INI`) |
| [`cuinfo`](cuinfo/SKILL.md) | `CUINFO.dat` test cassette inventory (incl. `CUINFO.dat`) |

## Install (per developer)

These are **personal-scope** skills: each skill must be a **direct child** of `~/.claude/skills/`
(Claude Code does not discover nested subfolders). Clone this repo anywhere, then run the installer,
which **symlinks** each skill into `~/.claude/skills/` so your edits stay live and `git pull` updates them.

```bash
git clone <this-repo-url> vcp-skills
cd vcp-skills
./install.sh
```

Then restart Claude Code and run `/help` — the skills (e.g. `/flow`, `/parameter`, `/vcp-start`) should appear.

To remove the symlinks later:

```bash
./install.sh --uninstall
```

## Editing & contributing

Because `install.sh` uses **symlinks**, editing a `SKILL.md` in your clone takes effect after a Claude
Code restart — no reinstall. Share changes the normal way: commit on a branch and open a pull request.

## Notes

- The skills assume a project that starts from the **default VCP workspace only** (no customer/`QT_`
  files yet). Worked examples that cite `feature_qt_base` are illustrative.
- The skills never edit the product base and never touch generated `.rc` — see `vcp-start` for the rules.
- `ndc-sim` and `cuinfo` carry their test data files (`NDC-SIM.INI`, `CUINFO.dat`) inside the skill folder.
