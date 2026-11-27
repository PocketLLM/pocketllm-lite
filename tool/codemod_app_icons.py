"""One-time codemod: Icon(Icons.x) -> AppIcon(AppIcons.x), plus generation of
lib/design_system/icons/app_icons.dart.

After this runs, change an icon app-wide by editing app_icons.dart only.
Run from the repo root: python tool/codemod_app_icons.py
"""
import os
import re
import sys

ROOT = "lib"
OUT = "lib/design_system/icons/app_icons.dart"

# Material icon (base name, without _rounded/_outlined/_outline/_sharp) -> key in
# lib/core/widgets/pulso/pulso_icon_data.g.dart. Anything not listed keeps its
# Material icon.
PULSO = {
    "search": "search", "settings": "settings", "tune": "slidersHorizontal",
    "delete": "trash", "delete_forever": "trash", "copy": "copy", "content_copy": "copy",
    "share": "share2", "add": "plus", "add_circle": "plus", "close": "x", "clear": "x",
    "check": "check", "check_circle": "circleCheck", "download": "download",
    "file_download": "download", "upload": "upload", "file_upload": "upload",
    "info": "info", "warning": "triangleAlert", "warning_amber": "triangleAlert",
    "error": "circleAlert", "mic": "mic", "mic_none": "mic", "mic_off": "micOff",
    "volume_up": "volume2", "volume_off": "volume2", "image": "image",
    "photo": "image", "photo_library": "image", "camera": "camera",
    "photo_camera": "camera", "camera_alt": "camera", "folder": "folder",
    "folder_open": "folder", "description": "fileText", "article": "fileText",
    "insert_drive_file": "fileText", "send": "send", "refresh": "refreshCw",
    "history": "rotateCcw", "star": "star", "bookmark": "bookmark",
    "label": "tag", "sell": "tag", "lock": "lock", "security": "shieldCheck",
    "verified_user": "shieldCheck", "shield": "shieldCheck", "wifi_off": "wifiOff",
    "cloud_off": "wifiOff", "language": "globe", "public": "globe", "bolt": "zap",
    "flash_on": "zap", "memory": "cpu", "person": "user", "account_circle": "user",
    "home": "house", "menu": "menu", "edit": "pencil", "play_arrow": "play",
    "pause": "pause", "stop": "square", "notifications": "bell", "schedule": "clock",
    "access_time": "clock", "link": "link", "layers": "layers", "build": "wrench",
    "terminal": "terminal", "smart_toy": "bot", "storage": "database",
    "sd_storage": "hardDrive", "translate": "languages", "palette": "palette",
    "dark_mode": "moon", "light_mode": "sun", "call_split": "gitBranch",
    "format_quote": "quote", "list": "list", "visibility": "eye",
    "thumb_up": "thumbsUp", "thumb_down": "thumbsDown", "flag": "flag",
    "attach_file": "paperclip", "library_books": "library", "edit_note": "notebookPen",
    "auto_awesome": "sparkles", "psychology": "brain", "thermostat": "thermometer",
    "phone_android": "smartphone", "battery_full": "battery",
    "keyboard_arrow_down": "chevronDown", "expand_more": "chevronDown",
    "chevron_right": "chevronRight", "arrow_back": "arrowLeft",
    "arrow_upward": "arrowUp", "more_vert": "ellipsis", "more_horiz": "ellipsis",
    "favorite": "heart", "scan": "scanText", "document_scanner": "scanText",
    "dns": "database", "table_chart": "list", "view_list": "list",
}

SUFFIX = re.compile(r"_(rounded|outlined|outline|sharp)$")


def base(name: str) -> str:
    previous = None
    while previous != name:
        previous = name
        name = SUFFIX.sub("", name)
    return name


def camel(name: str) -> str:
    head, *rest = name.split("_")
    return head + "".join(part.capitalize() for part in rest)


# Icon( ... Icons.name — only direct Icon() constructions are rewritten.
ICON_CALL = re.compile(r"\bIcon\(\s*(const\s+)?Icons\.([a-z0-9_]+)")
seen = {}


def rewrite(match):
    name = match.group(2)
    seen[name] = True
    return f"AppIcon(AppIcons.{camel(name)}"


changed = []
for folder, _, files in os.walk(ROOT):
    if "design_system" in folder or os.sep + "l10n" in folder:
        continue
    for filename in files:
        if not filename.endswith(".dart"):
            continue
        path = os.path.join(folder, filename)
        text = open(path, encoding="utf-8").read()
        new = ICON_CALL.sub(rewrite, text)
        # "const AppIcon(...)" stays const-valid only when every argument is
        # const; keep the original `const` keyword if it preceded Icon(.
        if new != text:
            # Add the import (relative) after the first import line.
            rel = os.path.relpath("lib/design_system/design_system.dart", folder).replace("\\", "/")
            if "design_system/design_system.dart" not in new:
                idx = new.index("import ")
                new = new[:idx] + f"import '{rel}';\n" + new[idx:]
            open(path, "w", encoding="utf-8").write(new)
            changed.append(path)

lines = []
for name in sorted(seen):
    pulso = PULSO.get(base(name))
    args = f"Icons.{name}" + (f", pulso: PulsoIcons.{pulso}" if pulso else "")
    lines.append(f"  static const {camel(name)} = AppIconSpec({args});")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "w", encoding="utf-8").write(
    """import 'package:flutter/material.dart';

import '../../core/widgets/pulso/pulso_icon_data.g.dart';
import 'app_icon_spec.dart';

/// Every icon the app draws, by name. This is the single place to change an
/// icon: swap the Material icon, or the animated `pulso:` key, and the whole
/// app follows. An entry without `pulso:` always draws the Material icon.
///
/// Names mirror the Material icon they replaced so they are easy to find.
abstract final class AppIcons {
"""
    + "\n".join(lines)
    + "\n}\n"
)
print(f"{len(changed)} files changed, {len(seen)} icons, {sum(1 for n in seen if PULSO.get(base(n)))} animated")
