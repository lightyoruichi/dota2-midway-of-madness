#!/usr/bin/env python3
"""Tiny Valve KeyValues (v1 text) parser. kv.load(path) -> nested dicts (duplicate keys: last wins,
except #base which is ignored). Handles // comments, quoted/unquoted tokens, [$CONDITIONALS]."""
import re, sys

TOK = re.compile(r'"((?:[^"\\]|\\.)*)"|//[^\n]*|(\{)|(\})|(\[[^\]]*\])|([^\s{}"]+)')


def parse(text):
    stack, cur, key = [], {}, None
    for m in TOK.finditer(text):
        s, ob, cb, cond, bare = m.groups()
        if cond is not None or m.group(0).startswith("//"):
            continue
        if ob:
            new = {}
            if key is not None:
                cur[key] = new
            stack.append(cur)
            cur, key = new, None
        elif cb:
            cur = stack.pop() if stack else cur
            key = None
        else:
            tok = s if s is not None else bare
            if key is None:
                key = tok
            else:
                if key != "#base":
                    cur[key] = tok
                key = None
    return cur


def load(path):
    raw = open(path, "rb").read()
    for enc in ("utf-8-sig", "utf-16"):
        try:
            return parse(raw.decode(enc))
        except UnicodeDecodeError:
            continue
    return parse(raw.decode("latin-1"))


if __name__ == "__main__" and len(sys.argv) < 2:
    d = parse('"a" { "u" "http://x" // c\n "b" "2" [$X] }')
    assert d == {"a": {"u": "http://x", "b": "2"}}, d
    print("ok")
elif __name__ == "__main__":
    import json, sys
    d = load(sys.argv[1])
    print(json.dumps(d, indent=1)[:3000])
