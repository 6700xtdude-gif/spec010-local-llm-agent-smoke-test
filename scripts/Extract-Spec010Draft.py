#!/usr/bin/env python3
"""
Extract-Spec010Draft.py - Pull the final assistant draft + session telemetry for one
SPEC-010 arm out of the OpenCode SQLite DB (read-only).

Usage: python Extract-Spec010Draft.py <ARM_ID> <DRAFTS_DIR>
Prints a JSON summary on stdout (consumed by Run-Spec010Matrix.ps1).
"""
import json
import sqlite3
import sys
import time
from pathlib import Path

DB = Path(r"C:\Users\6700XT\.local\share\opencode\opencode.db")


def main() -> int:
    arm = sys.argv[1]
    drafts_dir = Path(sys.argv[2])
    drafts_dir.mkdir(parents=True, exist_ok=True)

    db = sqlite3.connect(f"file:{DB.as_posix()}?mode=ro", uri=True)
    cur = db.cursor()

    row = cur.execute(
        "SELECT id, model, directory, cost, tokens_input, tokens_output, tokens_reasoning,"
        " tokens_cache_read, tokens_cache_write, time_created, time_updated"
        " FROM session_v2 WHERE title = ? ORDER BY time_created DESC LIMIT 1",
        (f"SPEC-010 {arm}",),
    ).fetchone()
    if not row:
        print(json.dumps({"arm": arm, "found": False}))
        return 1

    (sid, model, directory, cost, tok_in, tok_out, tok_re, tok_cr, tok_cw, tc, tu) = row

    msgs = cur.execute(
        "SELECT seq, type, data FROM session_message WHERE session_id=? ORDER BY seq", (sid,)
    ).fetchall()

    compactions = 0
    peak_ctx = 0
    msg_count = len(msgs)
    for seq, mt, raw in msgs:
        d = json.loads(raw) if raw else {}
        if mt == "compaction" or d.get("role") == "compaction":
            compactions += 1
        tok = d.get("tokens") or {}
        if isinstance(tok, dict):
            c = int(tok.get("input", 0) or 0) + int((tok.get("cache") or {}).get("read", 0) or 0)
            if c > peak_ctx:
                peak_ctx = c

    # Final assistant message with non-empty text; also track the largest text message.
    final_text = ""
    final_msg_id = None
    largest_text = ""
    largest_msg_id = None
    for seq, mt, raw in reversed(msgs):
        if mt != "assistant":
            continue
        d = json.loads(raw) if raw else {}
        # session_message.id is the message id (msg_...); fall back to it if data lacks one
        mid = d.get("id")
        if not mid:
            mid = cur.execute(
                "SELECT id FROM session_message WHERE session_id=? AND seq=?", (sid, seq)
            ).fetchone()[0]
        parts = cur.execute(
            "SELECT ordinal, type, data FROM session_part WHERE message_id=? ORDER BY ordinal", (mid,)
        ).fetchall()
        text = "\n".join(
            json.loads(pdata).get("text", "")
            for _o, pt, pdata in parts
            if pt == "text"
        ).strip()
        if text and len(text) > len(largest_text):
            largest_text, largest_msg_id = text, mid
        if text and not final_text:
            final_text, final_msg_id = text, mid
            break

    wall_s = round((tu - tc) / 1000.0, 1) if tu and tc else None

    draft_path = drafts_dir / f"{arm}.md"
    header = (
        f"# SPEC-010 Draft — Arm `{arm}`\n\n"
        f"> Extracted {time.strftime('%Y-%m-%d %H:%M')} from session `{sid}` "
        f"(model `{model}`, directory `{directory}`)\n>\n"
        f"> wall_s={wall_s} | messages={msg_count} | compactions={compactions} | "
        f"peak_ctx={peak_ctx} | tokens in/out/reasoning={tok_in}/{tok_out}/{tok_re}\n\n"
        f"---\n\n"
    )
    draft_path.write_text(header + final_text + "\n", encoding="utf-8")

    print(json.dumps({
        "arm": arm,
        "found": True,
        "session_id": sid,
        "model": model,
        "directory": directory,
        "wall_s": wall_s,
        "messages": msg_count,
        "compactions": compactions,
        "peak_ctx": peak_ctx,
        "tokens_input": tok_in,
        "tokens_output": tok_out,
        "tokens_reasoning": tok_re,
        "tokens_cache_read": tok_cr,
        "tokens_cache_write": tok_cw,
        "cost": cost,
        "final_text_chars": len(final_text),
        "largest_text_chars": len(largest_text),
        "draft_path": str(draft_path),
    }))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
