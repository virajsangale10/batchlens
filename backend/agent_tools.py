"""
BatchLens agent tools.

The investigation agent never reads the database directly. It calls these typed
tools, and every call is logged, so each conclusion can be traced back to the
records it came from.

TOOLS is in the tool-use format accepted by LLM APIs such as Claude's Messages
API. In the prototype the agent's steps are scripted; wiring these tools into an
LLM tool-use loop is the next step. Running this file calls the tools directly,
so it works without an API key:

    python agent_tools.py            # Python 3.9+, standard library only
"""

import json
import sqlite3
from pathlib import Path

HERE = Path(__file__).parent


def connect() -> sqlite3.Connection:
    """In-memory database built from schema.sql and seed.sql."""
    con = sqlite3.connect(":memory:")
    con.row_factory = sqlite3.Row
    con.executescript((HERE / "schema.sql").read_text(encoding="utf-8"))
    con.executescript((HERE / "seed.sql").read_text(encoding="utf-8"))
    return con


def _rows(cur) -> list:
    return [dict(r) for r in cur.fetchall()]


def _query(name: str) -> str:
    return (HERE / "queries" / f"{name}.sql").read_text(encoding="utf-8")


# ---------- tool implementations ----------

def find_exceptions(con, batch_id: str) -> list:
    return _rows(con.execute(_query("exceptions"), {"batch": batch_id}))


def get_entry(con, batch_id: str, ref: str) -> dict:
    row = con.execute(
        "SELECT * FROM entry WHERE batch_id = ? AND ref = ?", (batch_id, ref)
    ).fetchone()
    return dict(row) if row else {}


def get_instrument(con, instrument_id: str) -> dict:
    row = con.execute(
        "SELECT i.*, e.name AS equipment_name FROM instrument i "
        "JOIN equipment e ON e.id = i.equipment_id WHERE i.id = ?",
        (instrument_id,),
    ).fetchone()
    return dict(row) if row else {}


def get_material_lot(con, lot_id: str) -> dict:
    lot = con.execute("SELECT * FROM material_lot WHERE id = ?", (lot_id,)).fetchone()
    if not lot:
        return {}
    used_in = _rows(con.execute(
        "SELECT batch_id, qty_kg, used_on FROM lot_use WHERE lot_id = ?", (lot_id,)))
    return {**dict(lot), "used_in": used_in}


def get_training(con, operator_id: str, sop_id: str) -> dict:
    sop = con.execute("SELECT * FROM sop WHERE id = ?", (sop_id,)).fetchone()
    done = _rows(con.execute(
        "SELECT rev, completed_on FROM training WHERE operator_id = ? AND sop_id = ? ORDER BY rev",
        (operator_id, sop_id)))
    return {"sop": dict(sop) if sop else {}, "completed": done}


def find_related_batches(con, batch_id: str) -> list:
    return _rows(con.execute(_query("impact"), {"batch": batch_id}))


IMPL = {
    "find_exceptions": find_exceptions,
    "get_entry": get_entry,
    "get_instrument": get_instrument,
    "get_material_lot": get_material_lot,
    "get_training": get_training,
    "find_related_batches": find_related_batches,
}


def _tool(name, description, **props):
    return {
        "name": name,
        "description": description,
        "input_schema": {
            "type": "object",
            "properties": {k: {"type": "string", "description": v} for k, v in props.items()},
            "required": list(props),
        },
    }


TOOLS = [
    _tool("find_exceptions", "Run the deterministic rule checks on a batch and list every entry that broke a rule.",
          batch_id="Batch id, e.g. MF-24117"),
    _tool("get_entry", "Read one batch record entry with its limits, signers, equipment, instrument, lot and SOP.",
          batch_id="Batch id", ref="Entry reference, e.g. 3.2"),
    _tool("get_instrument", "Read an instrument, the equipment it belongs to and its calibration due date.",
          instrument_id="Instrument id, e.g. TT-204"),
    _tool("get_material_lot", "Read a material lot, its retest date and every batch that used it.",
          lot_id="Lot id, e.g. L-7781"),
    _tool("get_training", "Read an SOP's current revision and which revisions an operator has completed.",
          operator_id="Operator id, e.g. OP118", sop_id="SOP id, e.g. SOP-CMP-014"),
    _tool("find_related_batches", "List other batches that share a root cause with this batch's exceptions.",
          batch_id="Batch id"),
]


def call_tool(con, name: str, args: dict):
    """Dispatch one tool call, as an LLM tool-use loop would."""
    return IMPL[name](con, **args)


if __name__ == "__main__":
    con = connect()
    batch = "MF-24117"

    def show(name, **args):
        print(f"\n> {name}({', '.join(f'{k}={v}' for k, v in args.items())})")
        print(json.dumps(call_tool(con, name, args), indent=2, ensure_ascii=False))

    show("find_exceptions", batch_id=batch)
    show("get_entry", batch_id=batch, ref="3.2")
    show("get_instrument", instrument_id="TT-204")
    show("get_material_lot", lot_id="L-7781")
    show("get_training", operator_id="OP118", sop_id="SOP-CMP-014")
    show("find_related_batches", batch_id=batch)
