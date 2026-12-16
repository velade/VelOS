#!/usr/bin/env python3
import sys, tarfile, subprocess
from pathlib import Path

pkg_name = sys.argv[1]
out_dir = Path(sys.argv[2])

local_db = Path("/var/lib/pacman/local")
pkg_dirs = list(local_db.glob(f"{pkg_name}-*"))
# 精確匹配套件名稱（排除名稱前綴重疊如 foo-bar 與 foo）
matched = [d for d in pkg_dirs if d.name.rsplit("-", 2)[0] == pkg_name]
if not matched:
    sys.exit(1)

pdir = matched[0]
desc_lines = (pdir / "desc").read_text(encoding="utf-8").splitlines()

def get_field(name):
    vals = []
    in_sec = False
    for line in desc_lines:
        if line == f"%{name}%":
            in_sec = True
            continue
        if in_sec:
            if not line.strip():
                break
            vals.append(line.strip())
    return vals

ver = get_field("VERSION")[0]
arch = (get_field("ARCH") or ["any"])[0]
desc = (get_field("DESC") or [""])[0]
url = (get_field("URL") or [""])[0]
bdate = (get_field("BUILDDATE") or ["0"])[0]
size = (get_field("SIZE") or ["0"])[0]

pkginfo = [
    f"pkgname = {pkg_name}",
    f"pkgbase = {pkg_name}",
    f"pkgver = {ver}",
    f"pkgdesc = {desc}",
    f"url = {url}",
    f"builddate = {bdate}",
    f"packager = VelOS Local Repack",
    f"size = {size}",
    f"arch = {arch}",
]
for dep in get_field("DEPENDS"):
    pkginfo.append(f"depend = {dep}")
for prov in get_field("PROVIDES"):
    pkginfo.append(f"provides = {prov}")

files = []
in_files = False
for line in (pdir / "files").read_text(encoding="utf-8").splitlines():
    if line == "%FILES%":
        in_files = True
        continue
    if in_files and line.strip() and not line.endswith("/"):
        files.append(line.strip())

tar_path = out_dir / f"{pkg_name}-{ver}-{arch}.pkg.tar"
zst_path = out_dir / f"{pkg_name}-{ver}-{arch}.pkg.tar.zst"

with tarfile.open(tar_path, "w") as tf:
    import io
    info_bytes = ("\n".join(pkginfo) + "\n").encode("utf-8")
    ti = tarfile.TarInfo(name=".PKGINFO")
    ti.size = len(info_bytes)
    tf.addfile(ti, io.BytesIO(info_bytes))
    for f in files:
        fp = Path("/") / f
        if fp.exists() or fp.is_symlink():
            tf.add(fp, arcname=f, recursive=False)

subprocess.run(["zstd", "-q", "-f", "--rm", str(tar_path), "-o", str(zst_path)], check=True)
print(f"[原生無損重打包] 已成功生成: {zst_path.name}")
