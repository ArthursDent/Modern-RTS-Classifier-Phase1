"""Export the standard commander prompt without contacting a model."""
import argparse
import json
from pathlib import Path

from helper import Memory, SCHEMA, build_system, build_user


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("request", type=Path, help="JSON request in the game's helper request format")
    parser.add_argument("--out", type=Path, required=True, help="Output JSON containing messages and response schema")
    args = parser.parse_args()
    try:
        request = json.loads(args.request.read_text(encoding="utf-8-sig"))
        # A preview starts a fresh run, just like a new match ID in the helper.
        user = build_user(Memory(), request["observation"], request["actions"],
                          request["context"], request.get("results", []))
        output = {"messages": [{"role": "system", "content": build_system(request)},
                               {"role": "user", "content": user}], "response_schema": SCHEMA}
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.error("Cannot preview request: %s" % error)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(output, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("Prompt written to", args.out)


if __name__ == "__main__":
    main()
