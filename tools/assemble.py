"""Assemble notebook/ into the single self-contained TempleOS file.

It is a .DD document rather than .HC so the editor keeps the header's
colours instead of syntax-highlighting it; #include ignores extensions.

Layout of the result:

    header (a comment with buttons, status line and canvas)
    Kernel                      collapsed tree
      #ifndef HN_LOADED         so repeated clicks never recompile
        Core/...                one collapsed tree per file
        Saved state             rewritten by the SAVE button
        Notebook/...            TempleOS glue, ends by booting
      #endif
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NOTEBOOK = ROOT / "notebook"

CORE = ["Config", "Rng", "Data", "Mlp", "Train", "Presets", "Raster", "Frame", "Snapshot"]
TEMPLE = ["Runtime", "Worker", "Page", "Store", "Commands", "Boot"]

# Every button boots the kernel into the adam task (a no-op after the
# first time), then runs its command. %c/34 avoids nested quote escapes.
# -X drops the default "exit the document" flag of $MA$, +PU runs the
# macro in a popup task instead of typing it into the editor.
# The command goes through ExePrint because the lexer reads one token
# ahead: a bare HnCmd would be looked up before the kernel exists.
BUTTON = (
    '$MA-X+PU,"{label}",LM="Adam(\\"#include %c%s%c;\\",34,'
    'DocPut(Fs->parent_task)->filename.name,34);'
    'ExePrint(\\"HnCmd({cmd});\\");"$'
)
BUTTON_RE = re.compile(r'\{\{button "([^"]+)" (HN_CMD_\w+)\}\}')
LABEL_RE = re.compile(r"^\[ .+ \]$")


def tree(title: str, body: str) -> str:
    if not body.endswith("\n"):
        body += "\n"
    return f'$TR,"{title}"$\n$ID,2${body}$ID,-2$'


def code(path: Path) -> str:
    text = path.read_text()
    if not text.isascii():
        raise SystemExit(f"{path}: TempleOS only knows ASCII")
    return text.replace("$", "$$")


def button(match: re.Match) -> str:
    label, cmd = match.groups()
    if not LABEL_RE.match(label):
        raise SystemExit(f"button label must look like '[ Name ]': {label!r}")
    return BUTTON.format(label=label, cmd=cmd)


def header() -> str:
    text = (NOTEBOOK / "Header.DD").read_text()
    if not text.isascii():
        raise SystemExit("Header.DD: TempleOS only knows ASCII")
    return BUTTON_RE.sub(button, text)


def files(folder: str, names: list[str]) -> str:
    return "\n".join(tree(name, code(NOTEBOOK / folder / f"{name}.HC")) for name in names)


def assemble() -> str:
    state = (
        '$AN,"",A="state-begin"$'
        + code(NOTEBOOK / "State.HC")
        + '$AN,"",A="state-end"$'
    )
    kernel = "\n".join(
        [
            "#ifndef HN_LOADED",
            "#define HN_LOADED 1",
            tree("Core", files("Core", CORE)),
            tree("Saved state", state),
            tree("Notebook", files("Temple", TEMPLE)),
            "#endif",
        ]
    )
    return header() + tree("Kernel", kernel) + "\n"


def main() -> None:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build" / "HolyNotebook.DD"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(assemble())
    print(out)


if __name__ == "__main__":
    main()
