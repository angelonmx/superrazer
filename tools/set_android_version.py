#!/usr/bin/env python3
"""Set Godot's Android version name/code and runtime version from a release tag."""

from pathlib import Path
import re
import sys


def replace_section(text: str, section_name: str, transform) -> str:
    pattern = re.compile(rf"(?ms)(^\[{re.escape(section_name)}\]\s*\n)(.*?)(?=^\[|\Z)")
    match = pattern.search(text)
    if match is None:
        raise SystemExit(f"Missing [{section_name}] section")
    body = transform(match.group(2))
    return text[: match.start(2)] + body + text[match.end(2) :]


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("Usage: tools/set_android_version.py vMAJOR.MINOR.PATCH")
    match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)", sys.argv[1])
    if match is None:
        raise SystemExit("Release tag must use vMAJOR.MINOR.PATCH, for example v1.0.4")
    major, minor, patch = (int(value) for value in match.groups())
    if minor > 999 or patch > 999:
        raise SystemExit("Android version encoding supports minor and patch values from 0 to 999")
    version_code = major * 1_000_000 + minor * 1_000 + patch
    if version_code < 1 or version_code > 2_100_000_000:
        raise SystemExit("Computed Android versionCode is outside Android's supported range")
    version_name = f"{major}.{minor}.{patch}"

    root = Path(__file__).resolve().parents[1]
    project_path = root / "game/project.godot"
    preset_path = root / "game/export_presets.cfg"
    project = project_path.read_text(encoding="utf-8")
    preset = preset_path.read_text(encoding="utf-8")

    def set_project_version(body: str) -> str:
        updated, count = re.subn(r"(?m)^config/version=.*$", f'config/version="{version_name}"', body, count=1)
        if count == 0:
            name_line = re.search(r"(?m)^config/name=.*$", body)
            if name_line is None:
                raise SystemExit("[application] has no config/name entry")
            updated = body[: name_line.end()] + f'\nconfig/version="{version_name}"' + body[name_line.end() :]
        return updated

    def set_preset_version(body: str) -> str:
        updated, code_count = re.subn(r"(?m)^version/code=.*$", f"version/code={version_code}", body, count=1)
        updated, name_count = re.subn(r'(?m)^version/name=.*$', f'version/name="{version_name}"', updated, count=1)
        if code_count != 1 or name_count != 1:
            raise SystemExit("Android export preset must contain version/code and version/name")
        return updated

    project = replace_section(project, "application", set_project_version)
    preset = replace_section(preset, "preset.0.options", set_preset_version)
    project_path.write_text(project, encoding="utf-8")
    preset_path.write_text(preset, encoding="utf-8")
    print(f"Set Android versionName={version_name} versionCode={version_code}")


if __name__ == "__main__":
    main()
