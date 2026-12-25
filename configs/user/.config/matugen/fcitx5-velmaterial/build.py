#!/usr/bin/env python3
import json, os, re, subprocess

THEME_DIR = os.path.expanduser("~/.local/share/fcitx5/themes/VelMaterial")
COLOR_FILE = os.path.expanduser("~/.cache/fcitx5-velmaterial-colors.json")
CLASSICUI_CONF = os.path.expanduser("~/.config/fcitx5/conf/classicui.conf")

os.makedirs(THEME_DIR, exist_ok=True)

with open(COLOR_FILE) as f:
    c = json.load(f)

is_vertical = False
font_str = "Sans 11"
font_pt = 11.0
per_screen_dpi = True

if os.path.exists(CLASSICUI_CONF):
    with open(CLASSICUI_CONF) as f:
        content = f.read()
        if re.search(r"Vertical Candidate List\s*=\s*True", content, re.I):
            is_vertical = True
        if re.search(r"PerScreenDPI\s*=\s*False", content, re.I):
            per_screen_dpi = False
        m_font = re.search(r"^Font\s*=\s*(.+)$", content, re.M)
        if m_font:
            font_str = m_font.group(1).strip()
            m_pt = re.search(r"(\d+(?:\.\d+)?)\s*$", font_str)
            if m_pt:
                font_pt = float(m_pt.group(1))

# 3. 偵測系統 DPI
dpi = 96.0
if not per_screen_dpi:
    try:
        xrdb = subprocess.check_output(["xrdb", "-query"], text=True, stderr=subprocess.DEVNULL)
        m_dpi = re.search(r"Xft\.dpi:\s*(\d+(?:\.\d+)?)", xrdb)
        if m_dpi:
            dpi = float(m_dpi.group(1))
    except Exception:
        pass
elif os.environ.get("GDK_SCALE"):
    dpi = 96.0 * float(os.environ["GDK_SCALE"])

# 4. 動態計算單行像素高度與偶數對齊
line_height_px = round(font_pt * (dpi / 72.0) * 1.35)
text_pad_y = max(4, round(line_height_px * 0.25))
height = line_height_px + (text_pad_y * 2)
if height % 2 != 0:
    height += 1

padding = max(3, round(height * 0.1))

gap = 5  # 內外膠囊之間的均勻留白間距 (px)
content_pad = 0

if is_vertical:
    # 豎排：外框大圓角，內框小圓角，內縮 gap=5
    hl_rx = height * 0.42 + gap
    panel_rx = hl_rx + gap
    text_pad_x, text_pad_y = hl_rx * 1.5, hl_rx
    hl_expand_x, hl_expand_y = text_pad_x - gap, text_pad_y - gap  # 5, 3
else:
    # 橫排：外圓內圓雙膠囊，內縮 gap=5
    hl_rx = height / 2 + gap
    panel_rx = hl_rx + gap
    text_pad_x, text_pad_y = hl_rx * 1.5, hl_rx - gap / 2
    hl_expand_x, hl_expand_y = text_pad_x - gap, text_pad_y - gap  # 13, 5

def make_rounded_path_svg(size: int, r: float, fill: str, stroke: str = None, stroke_width: float = 1.0) -> str:
    offset = stroke_width / 2.0 if stroke else 0.0
    straight = max(0.0, size - 2.0 * (r + offset))
    d = (
        f"M {r + offset},{offset} "
        f"h {straight} "
        f"a {r},{r} 0 0 1 {r},{r} "
        f"v {straight} "
        f"a {r},{r} 0 0 1 -{r},{r} "
        f"h -{straight} "
        f"a {r},{r} 0 0 1 -{r},-{r} "
        f"v -{straight} "
        f"a {r},{r} 0 0 1 {r},-{r} z"
    )
    if stroke:
        style = f"fill:{fill};stroke:{stroke};stroke-width:{stroke_width};stroke-linecap:round;stroke-linejoin:round"
    else:
        style = f"fill:{fill};stroke:none"

    return (
        f'<?xml version="1.0" encoding="UTF-8" standalone="no"?>\n'
        f'<svg width="{size}" height="{size}" viewBox="0 0 {size} {size}" version="1.1" xmlns="http://www.w3.org/2000/svg">\n'
        f'  <path style="{style}" d="{d}" />\n'
        f'</svg>\n'
    )

panel_size = int(panel_rx * 2 + 16)
hl_size = int(hl_rx * 2 + 16)

panel_svg = make_rounded_path_svg(panel_size, panel_rx, fill=c['surface'], stroke=c["outline"], stroke_width=1.0)
hl_svg = make_rounded_path_svg(hl_size, hl_rx, fill=c["primary"], stroke=None)

with open(f"{THEME_DIR}/panel.svg", "w", encoding="utf-8") as f:
    f.write(panel_svg)
with open(f"{THEME_DIR}/highlight.svg", "w", encoding="utf-8") as f:
    f.write(hl_svg)

p_margin = int(panel_rx)

_SECTION_RE = re.compile(r"^\s*\[([^\]]+)\]\s*(?:#.*)?$")
_KV_RE = re.compile(r"^(\s*([A-Za-z0-9_.-]+)\s*=\s*)(.*)$")

def change_conf(content: str, key: str, value: str, section: str | None = None) -> str:
    """修改設定內容中指定 key 的值，保留註解行與排版，返回完整字串。"""
    current_section = ""
    new_lines: list[str] = []

    for line in content.splitlines(keepends=True):
        body = line.rstrip("\r\n")
        ending = line[len(body) :]

        if body.lstrip().startswith("#"):
            new_lines.append(line)
            continue

        sec_match = _SECTION_RE.match(body)
        if sec_match:
            current_section = sec_match.group(1).strip()
            new_lines.append(line)
            continue

        kv_match = _KV_RE.match(body)
        if kv_match:
            prefix, found_key, _ = kv_match.groups()
            section_ok = section is None or current_section == section
            if section_ok and found_key == key:
                line = f"{prefix}{value}{ending}"

        new_lines.append(line)

    return "".join(new_lines)
    
theme_path = f"{THEME_DIR}/theme.conf"

full_content = f'''[Metadata]
Name=VelMaterial
Version=1.0
Author=Velade
Description=Dynamic Material You Pill Theme for Fcitx5
ScaleWithDPI=True

[InputPanel]
EnableBlur=True
BlurMask=panel.svg
NormalColor={c['on_surface']}
HighlightCandidateColor={c['on_primary']}
HighlightColor={c['primary']}
HighlightBackgroundColor=#00000000
Spacing=2

[InputPanel/ShadowMargin]
Left=2
Right=2
Top=2
Bottom=2

[InputPanel/BlurMargin]
Left=0
Right=0
Top=0
Bottom=0

[InputPanel/ContentMargin]
Left={content_pad}
Right={content_pad}
Top={content_pad}
Bottom={content_pad}

[InputPanel/TextMargin]
Left={text_pad_x}
Right={text_pad_x}
Top={text_pad_y}
Bottom={text_pad_y}

[InputPanel/Background]
Image=panel.svg

[InputPanel/Background/Margin]
Left={p_margin}
Right={p_margin}
Top={p_margin}
Bottom={p_margin}

[InputPanel/Highlight]
Image=highlight.svg

[InputPanel/Highlight/Margin]
Left={hl_expand_x}
Right={hl_expand_x}
Top={hl_expand_y}
Bottom={hl_expand_y}
'''

if not os.path.exists(theme_path):
    os.makedirs(os.path.dirname(theme_path), exist_ok=True)
    with open(theme_path, "w", encoding="utf-8") as f:
        f.write(full_content)
else:
    with open(theme_path, "r", encoding="utf-8") as f:
        theme_conf = f.read()

    theme_conf = change_conf(theme_conf, "NormalColor", c['on_surface'], "InputPanel")
    theme_conf = change_conf(theme_conf, "HighlightCandidateColor", c['on_primary'], "InputPanel")
    theme_conf = change_conf(theme_conf, "HighlightColor", c['primary'], "InputPanel")
    theme_conf = change_conf(theme_conf, "HighlightBackgroundColor", "#00000000", "InputPanel")

    with open(theme_path, "w", encoding="utf-8") as f:
        f.write(theme_conf)

res = subprocess.run(
    [
        "busctl", "--user", "call",
        "org.fcitx.Fcitx5", "/controller",
        "org.fcitx.Fcitx.Controller1", "ReloadAddonConfig",
        "s", "classicui",
    ],
    check=False,
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
)
if res.returncode != 0:
    subprocess.run(["fcitx5-remote", "-r"], check=False)

