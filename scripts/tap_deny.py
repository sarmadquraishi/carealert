"""Tap Android's Don't allow button if the notification dialog is showing."""

import re
import subprocess
import time

ADB = r"C:\Users\msarm\AppData\Local\Android\sdk\platform-tools\adb.exe"


def adb(*args: str) -> str:
    result = subprocess.run([ADB, *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    return (result.stdout or "") + (result.stderr or "")


def main() -> None:
    deadline = time.time() + 120
    while time.time() < deadline:
        adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
        xml = adb("shell", "cat", "/sdcard/ui.xml")
        for label in ("Don't allow", "Don’t allow", "Deny"):
            match = re.search(
                rf'text="{re.escape(label)}"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',
                xml,
            )
            if not match:
                match = re.search(
                    rf'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"[^>]*text="{re.escape(label)}"',
                    xml,
                )
            if match:
                x1, y1, x2, y2 = map(int, match.groups())
                x, y = (x1 + x2) // 2, (y1 + y2) // 2
                adb("shell", "input", "tap", str(x), str(y))
                print(f"Tapped {label} at {x},{y}")
                return
        time.sleep(2)
    print("No deny button found")


if __name__ == "__main__":
    main()
