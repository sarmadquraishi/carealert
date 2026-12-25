"""Open the real test log in Notepad and save a screenshot of that window."""

import ctypes
import subprocess
import time
from ctypes import wintypes
from pathlib import Path

from PIL import ImageGrab

user32 = ctypes.windll.user32
LOG = Path(r"D:\MC 3\test_output\all_test_results.txt")
OUT = Path(r"D:\MC 3\screenshots\10_test_results.png")


def window_title(hwnd) -> str:
    length = user32.GetWindowTextLengthW(hwnd)
    buf = ctypes.create_unicode_buffer(length + 1)
    user32.GetWindowTextW(hwnd, buf, length + 1)
    return buf.value


def find_notepad():
    matches = []

    @ctypes.WINFUNCTYPE(ctypes.c_bool, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _lparam):
        if not user32.IsWindowVisible(hwnd):
            return True
        title = window_title(hwnd)
        if "all_test_results.txt" in title:
            matches.append((hwnd, title))
        return True

    user32.EnumWindows(callback, 0)
    print("Matching windows:", matches)
    return matches[0][0] if matches else None


def main() -> None:
    proc = subprocess.Popen(["notepad.exe", str(LOG)])
    hwnd = None
    for _ in range(25):
        time.sleep(0.4)
        hwnd = find_notepad()
        if hwnd:
            break
    if not hwnd:
        proc.terminate()
        raise SystemExit("Notepad window for the test log was not found")

    user32.ShowWindow(hwnd, 3)
    user32.BringWindowToTop(hwnd)
    # Alt key helps Windows allow a background process to take focus.
    user32.keybd_event(0x12, 0, 0, 0)
    user32.SetForegroundWindow(hwnd)
    user32.keybd_event(0x12, 0, 2, 0)
    time.sleep(1.0)

    foreground = user32.GetForegroundWindow()
    print("Foreground title:", window_title(foreground))
    print("Notepad title:", window_title(hwnd))

    rect = wintypes.RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(rect))
    print("Rect:", rect.left, rect.top, rect.right, rect.bottom)
    image = ImageGrab.grab(bbox=(rect.left, rect.top, rect.right, rect.bottom))
    image.save(OUT)
    print(f"Saved {OUT} size={image.size}")
    proc.terminate()


if __name__ == "__main__":
    main()
