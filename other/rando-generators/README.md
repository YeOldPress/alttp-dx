# Randomizer generators

These scripts write the randomizer's generated Zig files from the sources
alttpr.com runs. Each only reads those sources (as text, or with Python's
ast module); none of their code is run. Clone the sources somewhere outside
the repo first, then run the scripts with `python3 -I`.

| Script | Reads | Writes |
| --- | --- | --- |
| `vt_cases_convert.py` | VT's PHP tests (github.com/sporchia/alttp_vt_randomizer) | `src/rando/rules/vt_cases_*.zig` |
| `vt_text_gen.py` | VT's app/Text.php, Rom.php, Randomizer's strings/ files, Location/Drop/Ether.php, Bombos.php, Location/Pedestal.php and Region/Standard | `src/rando/vt_text.zig` |
| `enemizer_gen_tables.py` | Enemizer's C# (github.com/cassidoxa/Enimizer, 6.1.0.180) | `src/rando/enemy_tables.zig` |
| `er/gen_data.py`, `er/gen_rules.py`, `er/gen_hints.py` | The Entrance Randomizer (github.com/cassidoxa/ALttPEntranceRandomizer, commit 8a1ac4d) | `src/rando/er/data.zig`, `src/rando/er/rules_gen.zig`, `src/rando/er/hint_data.zig` |
| `er/gen_text.py` | The Entrance Randomizer's Text.py, Rom.py (write_strings) and Items.py; numbers its messages with `vt_text_gen.py`'s numbering | `src/rando/er/text_data.zig` |

    python3 -I vt_cases_convert.py <vt checkout> <this repo>
    python3 -I vt_text_gen.py <vt checkout> <this repo>
    python3 -I enemizer_gen_tables.py <Enimizer checkout> src/rando/enemy_tables.zig
    ER_SRC=<ER checkout> python3 -I er/gen_data.py
    ER_SRC=<ER checkout> python3 -I er/gen_rules.py
    ER_SRC=<ER checkout> python3 -I er/gen_hints.py
    ER_SRC=<ER checkout> python3 -I er/gen_text.py

The ER scripts find the repo from where they sit. Read each script's top
lines before running it, since how it takes its output path differs.
