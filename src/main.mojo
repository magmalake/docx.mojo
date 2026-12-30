"""CLI: extract plain text from .docx files (the `docxtotext` binary).

    docxtotext <file.docx> [more.docx ...]   extract text and print it
    docxtotext --info <file.docx>            list the ZIP members (no text)
    docxtotext --help

Run it via `pixi run extract -- …`.
Control characters in extracted text are escaped (\\xNN) so output never garbles
the terminal.
"""

from std.sys import argv
from docxtotext import read_file, extract_text, parse_central_directory


def _usage():
    print("usage: docxtotext [--info] <file.docx> [more.docx ...]")
    print("  -i, --info   list the ZIP members instead of the text")
    print("  -h, --help   show this help")


def _hexdigit(n: Int) -> String:
    return chr(48 + n) if n < 10 else chr(87 + n)  # 0-9, a-f


def _escape_controls(s: String) -> String:
    """Escape control characters as \\xNN (keep tab/newline; pass UTF-8 through)
    so extracted text can never garble the terminal."""
    var out = String("")
    for cp in s.codepoints():
        var v = Int(cp)
        if v == 9 or v == 10:
            out += chr(v)
        elif v < 32 or v == 127:
            out += "\\x" + _hexdigit((v >> 4) & 0xF) + _hexdigit(v & 0xF)
        else:
            out += chr(v)
    return out^


def main() raises:
    var a = argv()
    var info = False
    var files = List[String]()
    for i in range(1, len(a)):
        var arg = String(a[i])
        if arg == "-h" or arg == "--help":
            _usage()
            return
        elif arg == "-i" or arg == "--info":
            info = True
        else:
            files.append(arg)

    if len(files) == 0:
        _usage()
        return

    for fi in range(len(files)):
        var path = files[fi]
        if len(files) > 1:
            print("===== ", path, " =====", sep="")
        var data = read_file(path)
        if info:
            var entries = parse_central_directory(data)
            print("file:    ", path, sep="")
            print("  bytes:   ", len(data))
            print("  members: ", len(entries))
            for e in range(len(entries)):
                var m = "STORED" if entries[e].method == 0 else (
                    "DEFLATE" if entries[e].method == 8 else "method?"
                )
                print(
                    "    ",
                    entries[e].name,
                    "  (",
                    m,
                    ", ",
                    entries[e].uncomp_size,
                    " bytes)",
                    sep="",
                )
        else:
            print(_escape_controls(extract_text(data)))
