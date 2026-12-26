#!/usr/bin/env python3
"""Stands in for InlaneRunner.exe on the Mac. It answers like the real one and
writes every command to $INLANE_TEST_LOG. The table's file name says what happens."""
import os, sys, time, threading, queue

log = open(os.environ["INLANE_TEST_LOG"], "a", buffering=1)
lines = queue.Queue()


def say(*fields):
    sys.stdout.write("\t".join(fields) + "\n")
    sys.stdout.flush()


def listen():
    for line in sys.stdin:
        lines.put(line.rstrip("\n"))
    lines.put(None)


threading.Thread(target=listen, daemon=True).start()
say("ready")
while True:
    line = lines.get()
    log.write((line if line is not None else "PIPE CLOSED") + "\n")
    if line is None or line == "bye":
        break
    word = line.split("\t")[0]
    if word == "takeover":
        say("took")
    elif word == "pinballx":
        say("pinballx", "failed" if os.environ.get("INLANE_TEST_STUCK") else "ready")
    elif word == "shutdown":
        say("shutdown", "failed")
    elif word == "play":
        say("starting")
        if "never" in line:
            say("ended", "0", "never")
            continue
        time.sleep(0.2)
        say("playing")
        time.sleep(0.3)
        say("closing")
        say("ended", "100", "left")
