#!/usr/bin/env python3
"""Challenge #1: Echo — minimal Python equivalent of the Go Maelstrom starter."""

import itertools
import json
import sys


class Node:
  def __init__(self):
    self.id = None
    self.node_ids = []
    self.handlers = {}
    self.message_ids = itertools.count(1)

  def handle(self, message_type, handler):
    self.handlers[message_type] = handler

  def send(self, destination, body):
    body = {**body, "msg_id": next(self.message_ids)}
    message = {"src": self.id, "dest": destination, "body": body}
    print(json.dumps(message), flush=True)

  def reply(self, request, body):
    body = {**body, "in_reply_to": request["body"]["msg_id"]}
    self.send(request["src"], body)

  def run(self):
    for line in sys.stdin:
      if not line.strip():
        continue

      message = json.loads(line)
      body = message["body"]
      message_type = body["type"]

      if message_type == "init":
        self.id = body["node_id"]
        self.node_ids = body["node_ids"]
        self.reply(message, {"type": "init_ok"})
      else:
        handler = self.handlers.get(message_type)
        if handler is None:
          raise ValueError(f"Unhandled message type: {message_type}")
        handler(message)


def main():
  node = Node()

  def echo(message):
    body = {**message["body"], "type": "echo_ok"}
    node.reply(message, body)

  node.handle("echo", echo)
  node.run()


if __name__ == "__main__":
  main()
