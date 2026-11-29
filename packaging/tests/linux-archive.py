"""Reject traversal and external links before unpacking the portable AppDir."""
import posixpath
import sys
import tarfile


def validate(path):
    with tarfile.open(path, "r:gz") as archive:
        for member in archive:
            name = member.name
            if not (name == "LibraPix" or name.startswith("LibraPix/")):
                raise ValueError(f"Unexpected archive member: {name}")
            if ".." in name.split("/") or name.startswith("/"):
                raise ValueError(f"Unsafe archive path: {name}")
            if not (member.isfile() or member.isdir() or member.issym() or member.islnk()):
                raise ValueError(f"Unsupported archive entry: {name}")
            if member.issym() or member.islnk():
                target = member.linkname
                base = posixpath.dirname(name) if member.issym() else ""
                resolved = posixpath.normpath(posixpath.join(base, target))
                if target.startswith("/") or not resolved.startswith("LibraPix/"):
                    raise ValueError(f"External archive link: {name} -> {target}")


if __name__ == "__main__":
    validate(sys.argv[1])
