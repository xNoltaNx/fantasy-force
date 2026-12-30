#!/usr/bin/env python3
"""Build a concise player-facing CHANGELOG.md for CurseForge releases.

Uses the annotated git tag message when present (stripping any redundant
'FantasyForce <version>' header line) instead of BigWigsMods/packager's raw
multi-paragraph git commit log dump. Falls back to one-line non-merge commit
subjects only when a tag carries no release notes.

Usage:
    python3 tools/build-release-changelog.py <tag> [output_path]
"""

from datetime import datetime, timezone
import pathlib
import re
import subprocess
import sys


def _git(repo: pathlib.Path, *args: str) -> str:
    res = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return res.stdout if res.returncode == 0 else ""


def extract_tag_notes(tag: str, raw_message: str) -> str:
    """Return clean release notes from an annotated tag message."""
    lines = [ln.rstrip() for ln in raw_message.replace("\r\n", "\n").split("\n")]
    while lines and not lines[0].strip():
        lines.pop(0)
    if lines:
        title_re = re.compile(
            r"^(?:fantasy\s*force\s+)?v?" + re.escape(tag) + r"$",
            re.IGNORECASE,
        )
        if title_re.match(lines[0].strip()):
            lines.pop(0)
            while lines and not lines[0].strip():
                lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return "\n".join(lines)


def format_changelog(tag: str, date_str: str, body: str) -> str:
    """Format concise Markdown changelog for CurseForge."""
    clean_body = body.strip()
    if not clean_body:
        clean_body = f"- Release {tag}."
    return f"## {tag} ({date_str})\n\n{clean_body}\n"


def _release_date(repo: pathlib.Path, tag: str) -> str:
    tag_date = _git(repo, "for-each-ref", "--format=%(taggerdate:short)", f"refs/tags/{tag}").strip()
    if tag_date:
        return tag_date
    commit_date = _git(repo, "show", "-s", "--format=%cs", f"{tag}^{{commit}}").strip()
    if commit_date:
        return commit_date
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def _fallback_subjects(repo: pathlib.Path, tag: str) -> str:
    prev_tags = [
        t.strip()
        for t in _git(
            repo,
            "tag",
            "--list",
            "[0-9]*.[0-9]*.[0-9]*",
            "--sort=-v:refname",
            "--merged",
            f"{tag}^",
        ).splitlines()
        if t.strip() and t.strip() != tag
    ]
    if prev_tags:
        rev_range = f"{prev_tags[0]}..{tag}"
        subjects = _git(repo, "log", "--no-merges", "--pretty=format:- %s", rev_range).strip()
    else:
        subjects = _git(repo, "log", "--no-merges", "-n", "10", "--pretty=format:- %s", tag).strip()
    if not subjects:
        subjects = _git(repo, "log", "-n", "1", "--pretty=format:- %s", tag).strip()
    return subjects


def build_changelog(repo: pathlib.Path, tag: str) -> str:
    """Build concise Markdown changelog text for the given git tag."""
    obj_type = _git(repo, "cat-file", "-t", f"refs/tags/{tag}").strip()
    body = ""
    if obj_type == "tag":
        raw = _git(repo, "for-each-ref", "--format=%(contents)", f"refs/tags/{tag}")
        body = extract_tag_notes(tag, raw)
    if not body:
        body = _fallback_subjects(repo, tag)
    return format_changelog(tag, _release_date(repo, tag), body)


def main(argv: list[str]) -> int:
    if len(argv) < 2 or len(argv) > 3:
        sys.stderr.write("Usage: build-release-changelog.py <tag> [output_path]\n")
        return 2
    tag = argv[1].strip()
    out_path = pathlib.Path(argv[2]) if len(argv) == 3 else pathlib.Path("CHANGELOG.md")
    repo = pathlib.Path(".").resolve()
    content = build_changelog(repo, tag)
    out_path.write_text(content, encoding="utf-8", newline="\n")
    sys.stdout.write(content)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
