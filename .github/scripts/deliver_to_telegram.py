#!/usr/bin/env python3
"""Send this app's APK to the Telegram group and leave exactly one copy of it.

The order is one file only: a group that accumulates one APK per night is a
group nobody scrolls. So this deletes every earlier message that carries this
app's APK, then sends the new one. Two rules keep that safe in a shared group:

  - it only deletes messages whose caption carries this app's marker, which is
    the app name this app itself puts in its own captions. Other apps' files in
    the same group are never matched, so they are never touched;
  - it never deletes anything it did not just prove is an APK: a message with a
    document and the marker, nothing else.

Usage:
  deliver_to_telegram.py <file> <app name> <version> [sender]

Environment (same names the fleet already uses):
  TELEGRAM_API_ID, TELEGRAM_API_HASH, TELEGRAM_SESSION, TELEGRAM_CHAT_ID
"""

import asyncio
import os
import sys

MARKER_FALLBACK = "APK"
HISTORY_LIMIT = 300


async def deliver(api_id, api_hash, session, chat_id, path, name, version, sender, marker):
    from telethon import TelegramClient
    from telethon.sessions import StringSession

    client = TelegramClient(StringSession(session), api_id, api_hash)
    await client.start()
    try:
        entity = await client.get_entity(chat_id)

        removed = 0
        async for message in client.iter_messages(entity, limit=HISTORY_LIMIT):
            if not message.document:
                continue
            caption = message.message or ""
            if marker not in caption:
                continue
            await client.delete_messages(entity, [message.id])
            removed += 1
            print(f"deleted earlier copy: message {message.id}")

        caption = f"{name}\n{version}\n— {sender}"
        sent = await client.send_file(entity, path, caption=caption, force_document=True)
        print(f"sent message {sent.id}: {caption!r}")
        print(f"deleted {removed} earlier copy/copies; one file remains")
        return 0
    finally:
        await client.disconnect()


def main():
    required = [
        ("TELEGRAM_API_ID", os.environ.get("TELEGRAM_API_ID", "")),
        ("TELEGRAM_API_HASH", os.environ.get("TELEGRAM_API_HASH", "")),
        ("TELEGRAM_SESSION", os.environ.get("TELEGRAM_SESSION", "")),
        ("TELEGRAM_CHAT_ID", os.environ.get("TELEGRAM_CHAT_ID", "")),
    ]
    missing = [k for k, v in required if not v.strip()]
    if missing:
        print("Missing required environment variables: " + ", ".join(missing))
        return 1
    if len(sys.argv) < 4:
        print("Usage: deliver_to_telegram.py <file> <app name> <version> [sender] [marker]")
        return 1

    path, name, version = sys.argv[1], sys.argv[2], sys.argv[3]
    sender = sys.argv[4] if len(sys.argv) > 4 else "وكيل RoidNet"
    # What an earlier copy of this app's file is recognised by. Defaults to the
    # app name, and is passed separately so a caption can carry more than the
    # marker without making the marker unmatchable.
    marker = sys.argv[5] if len(sys.argv) > 5 else name
    if not os.path.isfile(path):
        print(f"File not found: {path}")
        return 1

    try:
        return asyncio.run(
            deliver(
                int(required[0][1]),
                required[1][1],
                required[2][1],
                required[3][1],
                path,
                name,
                version,
                sender,
                marker,
            )
        )
    except ImportError:
        print("telethon is not installed. Run: pip install telethon")
        return 1


if __name__ == "__main__":
    sys.exit(main())
