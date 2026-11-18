#!/usr/bin/env python3

import json
import sys


def main():
  node_id = None
  messages = []

  for line in sys.stdin:
    message = json.loads(line)
    body = message["body"]

    if body["type"] == "init":
      node_id = body["node_id"]
      reply = {"type": "init_ok"}
    elif body["type"] == "topology":
      reply = {"type": "topology_ok"}
    elif body["type"] == "broadcast":
      messages.append(body["message"])
      reply = {"type": "broadcast_ok"}
    elif body["type"] == "read":
      reply = {"type": "read_ok", "messages": messages}
    else:
      raise ValueError(f"Unknown message type: {body['type']}")

    reply["in_reply_to"] = body["msg_id"]
    print(json.dumps({"src": node_id, "dest": message["src"], "body": reply}), flush=True)


if __name__ == "__main__":
  main()