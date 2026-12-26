"""Swift-forrás szövegliteráljainak kigyűjtése, a behelyettesítéseket {1}, {2}… alakra hozva."""

def literals(src):
    """(kezdet, vég, kulcs) minden egysoros literálra; a megjegyzések és a nyers literálok kimaradnak."""
    out, i, n = [], 0, len(src)
    while i < n:
        if src.startswith("//", i):
            i = src.find("\n", i)
            if i < 0: break
        elif src.startswith("/*", i):
            i = src.find("*/", i) + 2
        elif src[i] == "#" and src.startswith('#"', i):
            triple = src.startswith('#"""', i)
            i = src.find('"""#' if triple else '"#', i + (4 if triple else 2)) + (4 if triple else 2)
        elif src.startswith('"""', i):
            i = src.find('"""', i + 3) + 3
        elif src[i] == '"':
            end, key, inner = _read(src, i)
            out.append((i, end, key))
            out += inner
            i = end
        else:
            i += 1
    return out

def _read(src, start):
    i, key, count, inner = start + 1, "", 0, []
    while src[i] != '"':
        if src.startswith("\\(", i):
            count += 1
            key += "{%d}" % count
            depth, j = 1, i + 2
            while depth:
                if src[j] == '"':
                    end, k, more = _read(src, j)
                    inner.append((j, end, k))
                    inner += more
                    j = end
                    continue
                depth += {"(": 1, ")": -1}.get(src[j], 0)
                j += 1
            i = j
        elif src[i] == "\\":
            key += {"n": "\n", "t": "\t"}.get(src[i + 1], src[i + 1])
            i += 2
        else:
            key += src[i]
            i += 1
    return i + 1, key, inner

def table(path):
    """A Translations.swift tartalma: kulcs → {nyelv: szöveg}, és az ismétlődő kulcsok."""
    t, key, twice = {}, None, []
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("= "):
            key = line[2:]
            if key in t: twice.append(key)
            t[key] = {}
        elif key and len(line) > 3 and line[2] == " " and line[:2].isalpha():
            t[key][line[:2]] = line[3:]
    return t, twice
