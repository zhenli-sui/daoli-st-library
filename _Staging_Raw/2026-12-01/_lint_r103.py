import re, sys, os, glob, json

FILES = sys.argv[1:]
if not FILES:
    print("usage: lint.py file1 file2 ...")
    sys.exit(1)

BAN = ["PROPERTY", "METHOD", "END_PROPERTY", "DOWNTO", "LOWER_BOUND", "UPPER_BOUND"]
FULLWIDTH = ["（", "）", "；", "，"]
TOTAL = 0
problems = {}

def strip_comments(s):
    out = []
    i = 0
    n = len(s)
    depth = 0
    while i < n:
        if depth == 0 and s.startswith("(*", i):
            depth = 1
            out.append(" ")
            i += 2
            continue
        if depth > 0:
            if s.startswith("*)", i):
                depth = 0
                i += 2
                continue
            out.append("\n" if s[i] == "\n" else " ")
            i += 1
            continue
        if depth == 0 and s.startswith("//", i):
            while i < n and s[i] != "\n":
                out.append(" ")
                i += 1
            continue
        out.append(s[i])
        i += 1
    return "".join(out)

def count_word(text, w):
    return len(re.findall(r"\b" + w + r"\b", text))

report = []
for f in FILES:
    src = open(f, encoding="utf-8").read()
    lines = src.count("\n")
    TOTAL += lines
    code = strip_comments(src)
    bad = []
    for w in BAN:
        c = count_word(code, w)
        if c: bad.append(f"BAN:{w}={c}")
    for w in FULLWIDTH:
        if w in code: bad.append(f"FULLWIDTH_DELIM:{w}")
    # structural
    nfb = count_word(code, "FUNCTION_BLOCK")
    nefb = count_word(code, "END_FUNCTION_BLOCK")
    nf = len(re.findall(r"^\s*FUNCTION\s+FC_\w+\s*:", code, re.M))
    nef = count_word(code, "END_FUNCTION")
    ncase = count_word(code, "CASE")
    nendcase = count_word(code, "END_CASE")
    nif = count_word(code, "IF")
    nendif = count_word(code, "END_IF")
    nfor = count_word(code, "FOR")
    nendfor = count_word(code, "END_FOR")
    nwhile = count_word(code, "WHILE")
    nendwhile = count_word(code, "END_WHILE")
    nvar = len(re.findall(r"^\s*VAR(_INPUT|_OUTPUT|_IN_OUT|_CONSTANT|_GLOBAL|_TEMP|_ACCESS)?(\s+(CONSTANT|RETAIN|NON_RETAIN|PERSISTENT))?\s*$", code, re.M))
    nendvar = count_word(code, "END_VAR")
    if nfb != nefb: bad.append(f"FB_UNBALANCED {nfb}/{nefb}")
    if nf != nef: bad.append(f"FC_UNBALANCED {nf}/{nef}")
    if ncase != nendcase: bad.append(f"CASE_UNBALANCED {ncase}/{nendcase}")
    if nif != nendif: bad.append(f"IF_UNBALANCED {nif}/{nendif}")
    if nfor != nendfor: bad.append(f"FOR_UNBALANCED {nfor}/{nendfor}")
    if nwhile != nendwhile: bad.append(f"WHILE_UNBALANCED {nwhile}/{nendwhile}")
    if nvar != nendvar: bad.append(f"VAR_UNBALANCED {nvar}/{nendvar}")
    if code.count("(") != code.count(")"): bad.append(f"PAREN {code.count('(')}/{code.count(')')}")
    # CASE without ELSE
    for m in re.finditer(r"CASE\b", code):
        seg = code[m.start():]
        e = seg.find("END_CASE")
        if e < 0: continue
        if "ELSE" not in seg[:e]: bad.append("CASE_NO_ELSE")
    # outputs with underscore prefix
    for vm in re.finditer(r"VAR_OUTPUT(.*?)END_VAR", code, re.S):
        for decl in re.finditer(r"^\s*(_\w+)\s*:", vm.group(1), re.M):
            bad.append(f"OUTPUT_UNDERSCORE:{decl.group(1)}")
    # real(...) constructor casts
    for cm in re.finditer(r"\b(REAL|LREAL|INT|DINT|UINT|WORD|DWORD)\s*\(", code):
        bad.append(f"CTOR_CAST:{cm.group(1)}(@{code[:cm.start()].count(chr(10))+1})")
    if bad:
        problems[os.path.basename(f)] = bad
    report.append((os.path.basename(f), lines, bad))

print("files=%d total_lines=%d" % (len(FILES), TOTAL))
if FILES:
    ls = [r[1] for r in report]
    print("min=%d max=%d" % (min(ls), max(ls)))
for name, lines, bad in report:
    flag = "OK " if not bad else "BAD"
    print(f"{flag} {name:42s} {lines:4d}  {'; '.join(bad) if bad else ''}")
