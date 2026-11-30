import os
import re
import struct
import glob

ROOT = r"c:\Users\ssste\Desktop\The fire rises Bernkastel USA"

errors = []
warnings = []

def strip_comments(text):
    out = []
    in_quote = False
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == '"' and (i == 0 or text[i - 1] != '\\'):
            in_quote = not in_quote
            out.append(c)
        elif c == '#' and not in_quote:
            while i < n and text[i] != '\n':
                i += 1
            if i < n:
                out.append('\n')
        else:
            out.append(c)
        i += 1
    return ''.join(out)

# 1. Encoding, BOM, and Brace Balance across .txt, .gui, .gfx
script_files = []
for pattern in ["common/**/*.txt", "events/*.txt", "interface/*.gui", "interface/*.gfx"]:
    script_files.extend(glob.glob(os.path.join(ROOT, pattern), recursive=True))

for path in sorted(set(script_files)):
    rel = os.path.relpath(path, ROOT)
    with open(path, "rb") as f:
        raw = f.read()
    if raw.startswith(b"\xef\xbb\xbf"):
        errors.append(f"[BOM] Script file has forbidden UTF-8 BOM: {rel}")
    try:
        text = raw.decode("utf-8-sig")
    except UnicodeDecodeError as e:
        errors.append(f"[ENCODING] Invalid UTF-8 in {rel}: {e}")
        continue

    clean = strip_comments(text)
    # Strip quoted strings before counting braces
    no_quotes = re.sub(r'"(?:\\.|[^"\\])*"', '""', clean)
    depth = 0
    for idx, ch in enumerate(no_quotes):
        if ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth < 0:
                line_no = no_quotes[:idx].count('\n') + 1
                errors.append(f"[BRACE] Extra '}}' in {rel}:{line_no}")
                break
    if depth != 0:
        errors.append(f"[BRACE] Unclosed '{{' in {rel} (final depth={depth})")

    # Check stale references & bad TFR macros
    if "BERN_gameboard_telemetry_dm" in clean:
        errors.append(f"[STALE] BERN_gameboard_telemetry_dm still referenced in {rel}")
    if re.search(r'\badd_threat\s*=', clean):
        errors.append(f"[SYNTAX] Invalid effect 'add_threat =' in {rel} (use add_named_threat)")
    for bad_macro in re.finditer(r'\b(add_income|add_debt|add_inflation)\s*=\s*(?!yes\b|\{)([^\s}]+)', clean):
        errors.append(f"[MACRO] TFR macro must be '{bad_macro.group(1)} = yes', found '={bad_macro.group(2)}' in {rel}")

# 2. YML BOM, syntax, color codes, duplicates
loc_keys = {}
yml_files = glob.glob(os.path.join(ROOT, "localisation", "**", "*.yml"), recursive=True)
valid_color_codes = set("CLWBRGbgYHTO123456789t!Mm")  # Excluding invalid §0!

for ypath in sorted(yml_files):
    rel = os.path.relpath(ypath, ROOT)
    with open(ypath, "rb") as f:
        raw = f.read()
    if not raw.startswith(b"\xef\xbb\xbf"):
        errors.append(f"[BOM] YML missing UTF-8 BOM: {rel}")
    try:
        text = raw.decode("utf-8-sig")
    except UnicodeDecodeError as e:
        errors.append(f"[ENCODING] Invalid UTF-8 in {rel}: {e}")
        continue

    lines = text.splitlines()
    for lno, line in enumerate(lines, 1):
        stripped = line.strip()
        if not stripped or stripped.startswith('#') or stripped == "l_russian:":
            continue
        m = re.match(r'^([^\s:]+):(\d*)\s+"(.*)"\s*(?:#.*)?$', stripped)
        if not m:
            errors.append(f"[YML SYNTAX] Bad loc line in {rel}:{lno}: {stripped[:80]}")
            continue
        k, ver, val = m.groups()
        if k in loc_keys:
            errors.append(f"[YML DUP] Duplicate key '{k}' at {rel}:{lno} (first at line {loc_keys[k]})")
        loc_keys[k] = lno
        for cm in re.finditer(r'§(.)', val):
            code = cm.group(1)
            if code not in valid_color_codes:
                errors.append(f"[COLOR] Invalid Paradox color code '§{code}' in {rel}:{lno} ({k})")

# 3. Parse GFX sprites and check binary headers on disk (supports nested blocks like progressbartype size={})
sprites = {}
gfx_files = glob.glob(os.path.join(ROOT, "interface", "*.gfx"))
for gpath in gfx_files:
    rel = os.path.relpath(gpath, ROOT)
    with open(gpath, "r", encoding="utf-8-sig") as f:
        gtext = strip_comments(f.read())
    for block in re.finditer(r'(spriteType|progressbartype)\s*=\s*\{', gtext):
        start = block.end()
        d = 1
        pos = start
        while pos < len(gtext) and d > 0:
            if gtext[pos] == '{':
                d += 1
            elif gtext[pos] == '}':
                d -= 1
            pos += 1
        body = gtext[start:pos-1]
        nm = re.search(r'name\s*=\s*"([^"]+)"', body)
        if not nm:
            continue
        sname = nm.group(1)
        textures = re.findall(r'(?:texturefile|textureFile1|textureFile2)\s*=\s*"([^"]+)"', body, re.IGNORECASE)
        sprites[sname] = textures
        for tex in textures:
            disk_path = os.path.join(ROOT, tex.replace("/", os.sep))
            if not os.path.exists(disk_path):
                errors.append(f"[ASSET MISSING] {sname} -> {tex} (referenced in {rel})")
                continue
            with open(disk_path, "rb") as tf:
                hdr = tf.read(128)
            ext = os.path.splitext(disk_path)[1].lower()
            if ext == ".png":
                if not hdr.startswith(b"\x89PNG\r\n\x1a\n") or len(hdr) < 24:
                    errors.append(f"[PNG] Invalid PNG magic in {tex}")
                else:
                    w, h = struct.unpack(">II", hdr[16:24])
                    if "gfx/interface/goals/" in tex and (w, h) != (160, 140):
                        errors.append(f"[SIZE] Focus icon {tex} is {w}x{h}, expected 160x140")
                    elif "gfx/event_pictures/" in tex and (w, h) != (500, 250):
                        errors.append(f"[SIZE] Event pic {tex} is {w}x{h}, expected 500x250")
            elif ext == ".dds":
                if not hdr.startswith(b"DDS ") or len(hdr) < 128:
                    errors.append(f"[DDS] Invalid DDS header in {tex}")
                else:
                    dwSize, dwFlags, dwHeight, dwWidth = struct.unpack("<IIII", hdr[4:20])
                    fourcc = hdr[84:88]
                    if dwSize != 124:
                        errors.append(f"[DDS] Bad dwSize={dwSize} in {tex}")
                    if fourcc == b"DX10":
                        errors.append(f"[DDS] Forbidden DX10 FourCC in {tex}")
                    if "gfx/superevents/" in tex and (dwWidth, dwHeight) != (556, 320):
                        errors.append(f"[SIZE] Superevent {tex} is {dwWidth}x{dwHeight}, expected 556x320")
                    elif "gfx/interface/goals/" in tex and (dwWidth, dwHeight) != (160, 140):
                        errors.append(f"[SIZE] Focus icon {tex} is {dwWidth}x{dwHeight}, expected 160x140")
                    elif "gfx/event_pictures/" in tex and (dwWidth, dwHeight) != (500, 250):
                        errors.append(f"[SIZE] Event pic {tex} is {dwWidth}x{dwHeight}, expected 500x250")

# 4. Validate Focus Tree structure, prereqs, resolved coordinates, icons & loc
focus_path = os.path.join(ROOT, "common", "national_focus", "USA_bernkastel_focus.txt")
with open(focus_path, "r", encoding="utf-8-sig") as f:
    ftext = strip_comments(f.read())

focuses = {}
# Extract each top-level focus = { ... } block cleanly by brace counting
for m in re.finditer(r'(?m)^\tfocus\s*=\s*\{', ftext):
    start = m.end()
    d = 1
    pos = start
    while pos < len(ftext) and d > 0:
        if ftext[pos] == '{':
            d += 1
        elif ftext[pos] == '}':
            d -= 1
        pos += 1
    body = ftext[start:pos-1]
    fid_m = re.search(r'\bid\s*=\s*(\S+)', body)
    if not fid_m:
        continue
    fid = fid_m.group(1)
    if fid in focuses:
        errors.append(f"[FOCUS] Duplicate focus id: {fid}")
    icon_m = re.search(r'\bicon\s*=\s*(\S+)', body)
    x_m = re.search(r'(?m)^\t\tx\s*=\s*(-?\d+)', body)
    y_m = re.search(r'(?m)^\t\ty\s*=\s*(-?\d+)', body)
    rel_m = re.search(r'\brelative_position_id\s*=\s*(\S+)', body)
    prereqs = []
    for pblk in re.finditer(r'\bprerequisite\s*=\s*\{([^}]*)\}', body):
        prereqs.extend(re.findall(r'\bfocus\s*=\s*(\S+)', pblk.group(1)))
    mutexes = []
    for mblk in re.finditer(r'\bmutually_exclusive\s*=\s*\{([^}]*)\}', body):
        mutexes.extend(re.findall(r'\bfocus\s*=\s*(\S+)', mblk.group(1)))

    focuses[fid] = {
        "icon": icon_m.group(1) if icon_m else None,
        "x": int(x_m.group(1)) if x_m else 0,
        "y": int(y_m.group(1)) if y_m else 0,
        "rel": rel_m.group(1) if rel_m else None,
        "prereqs": prereqs,
        "mutexes": mutexes,
    }
    if fid not in loc_keys:
        errors.append(f"[LOC] Missing focus title loc: {fid}")
    if f"{fid}_desc" not in loc_keys:
        errors.append(f"[LOC] Missing focus desc loc: {fid}_desc")
    ic = focuses[fid]["icon"]
    if not ic or ic not in sprites:
        errors.append(f"[ICON] Focus {fid} missing sprite '{ic}' in .gfx")
    elif f"{ic}_shine" not in sprites:
        errors.append(f"[ICON] Focus {fid} missing shine sprite '{ic}_shine' in .gfx")

for fid, fdata in focuses.items():
    for pr in fdata["prereqs"]:
        if pr not in focuses:
            errors.append(f"[FOCUS] {fid} references missing prerequisite '{pr}'")
    for mx in fdata["mutexes"]:
        if mx not in focuses:
            errors.append(f"[FOCUS] {fid} references missing mutually_exclusive '{mx}'")
    if fdata["rel"] and fdata["rel"] not in focuses:
        errors.append(f"[FOCUS] {fid} references missing relative_position_id '{fdata['rel']}'")

def resolve_pos(fid, stack=None):
    if stack is None:
        stack = set()
    if fid in stack:
        errors.append(f"[FOCUS] relative_position_id cycle at {fid}")
        return (0, 0)
    fd = focuses[fid]
    if fd["rel"] and fd["rel"] in focuses:
        px, py = resolve_pos(fd["rel"], stack | {fid})
        return (px + fd["x"], py + fd["y"])
    return (fd["x"], fd["y"])

resolved = {fid: resolve_pos(fid) for fid in focuses}
coords_by_row = {}
for fid, (ax, ay) in resolved.items():
    if ax < 0 or ay < 0:
        errors.append(f"[FOCUS POS] Negative coordinate for {fid}: ({ax}, {ay})")
    coords_by_row.setdefault(ay, []).append((ax, fid))

for row, items in sorted(coords_by_row.items()):
    items.sort()
    for i in range(len(items) - 1):
        x1, f1 = items[i]
        x2, f2 = items[i + 1]
        if abs(x2 - x1) < 2:
            errors.append(f"[FOCUS OVERLAP] Row y={row}: {f1} (x={x1}) overlaps {f2} (x={x2})")

# 5. Events coverage: picture + title/desc/options loc
for epath in sorted(glob.glob(os.path.join(ROOT, "events", "*.txt"))):
    erel = os.path.relpath(epath, ROOT)
    with open(epath, "r", encoding="utf-8-sig") as f:
        etext = strip_comments(f.read())
    for m in re.finditer(r'(?m)^country_event\s*=\s*\{', etext):
        start = m.end()
        d = 1
        pos = start
        while pos < len(etext) and d > 0:
            if etext[pos] == '{':
                d += 1
            elif etext[pos] == '}':
                d -= 1
            pos += 1
        ebody = etext[start:pos-1]
        eid_m = re.search(r'\bid\s*=\s*(\S+)', ebody)
        if not eid_m:
            continue
        eid = eid_m.group(1)
        pic_m = re.search(r'\bpicture\s*=\s*(\S+)', ebody)
        if pic_m and pic_m.group(1) not in sprites:
            errors.append(f"[EVENT PIC] Event {eid} ({erel}) missing picture sprite '{pic_m.group(1)}'")
        for tag in ["title", "desc", "name"]:
            for km in re.finditer(rf'\b{tag}\s*=\s*([A-Za-z0-9_.]+)', ebody):
                k = km.group(1)
                if k not in loc_keys:
                    errors.append(f"[LOC] Missing event loc '{k}' in {eid} ({erel})")

# 6. Ideas, Decisions, Scripted GUI loc & sprite checks
ideas_dir = glob.glob(os.path.join(ROOT, "common", "ideas", "*.txt"))
for ipath in ideas_dir:
    with open(ipath, "r", encoding="utf-8-sig") as f:
        itext = strip_comments(f.read())
    # Match BERN_ ideas / laws / devs
    for im in re.finditer(r'\b(BERN_[a-zA-Z0-9_]+|USA_catbox_republic|USA_gameboard_administration|USA_schedule_policy_furniture|USA_red_truth_monopoly|USA_platinum_seigniorage|USA_pocket_rescissions_spirit|USA_the_threat_that_leaves_chance|USA_existential_boredom_threat|USA_glorious_ambiguity_nato)\s*=\s*\{', itext):
        iid = im.group(1)
        if iid not in loc_keys:
            errors.append(f"[LOC] Missing idea/law loc: {iid}")

with open(os.path.join(ROOT, "common", "decisions", "bernkastel_decisions.txt"), "r", encoding="utf-8-sig") as f:
    dtext = strip_comments(f.read())
for dm in re.finditer(r'(?m)^\t(BERN_[a-zA-Z0-9_]+)\s*=\s*\{', dtext):
    did = dm.group(1)
    if did not in loc_keys:
        errors.append(f"[LOC] Missing decision loc: {did}")
    if f"{did}_desc" not in loc_keys:
        warnings.append(f"[LOC] Decision '{did}_desc' missing (optional on some sub-decisions)")

for dicon in re.findall(r'\bicon\s*=\s*(\S+)', dtext):
    if f"GFX_decision_{dicon}" not in sprites and dicon not in sprites:
        errors.append(f"[DECISION ICON] Missing sprite GFX_decision_{dicon}")

# Scripted GUI & .gui text / tooltip / sprite check
gui_files = glob.glob(os.path.join(ROOT, "interface", "*.gui"))
gui_elements = set()
for gpath in gui_files:
    grel = os.path.relpath(gpath, ROOT)
    with open(gpath, "r", encoding="utf-8-sig") as f:
        gtext = strip_comments(f.read())
    for em in re.finditer(r'\bname\s*=\s*"([^"]+)"', gtext):
        gui_elements.add(em.group(1))
    for sm in re.finditer(r'\b(?:spriteType|quadTextureSprite)\s*=\s*"([^"]+)"', gtext):
        sp = sm.group(1)
        if sp.startswith("GFX_bern_") or sp.startswith("GFX_sp_") or sp.startswith("GFX_portrait_") or sp.startswith("GFX_decision_"):
            if sp not in sprites:
                errors.append(f"[GUI SPRITE] Missing sprite '{sp}' referenced in {grel}")
    for lm in re.finditer(r'\b(?:text|buttonText|pdx_tooltip)\s*=\s*"([^"]+)"', gtext):
        lk = lm.group(1)
        if not lk or lk.startswith("["):
            continue
        if lk not in loc_keys:
            errors.append(f"[GUI LOC] Missing GUI loc key '{lk}' referenced in {grel}")

# Check custom tooltips and named threats across all mod scripts
for spath in glob.glob(os.path.join(ROOT, "common", "**", "*.txt"), recursive=True) + glob.glob(os.path.join(ROOT, "events", "*.txt")):
    srel = os.path.relpath(spath, ROOT)
    with open(spath, "r", encoding="utf-8-sig") as f:
        stext = strip_comments(f.read())
    for cm in re.finditer(r'\bcustom_effect_tooltip\s*=\s*(\S+)', stext):
        ck = cm.group(1)
        if ck not in loc_keys:
            errors.append(f"[LOC] Missing custom_effect_tooltip '{ck}' in {srel}")
    for th in re.finditer(r'\badd_named_threat\s*=\s*\{[^}]*\bname\s*=\s*(\S+)', stext):
        tk = th.group(1)
        if tk not in loc_keys:
            errors.append(f"[LOC] Missing named threat loc '{tk}' in {srel}")
    for cf in re.finditer(r'\bhas_completed_focus\s*=\s*(BERN_\S+)', stext):
        fk = cf.group(1)
        if fk not in focuses:
            errors.append(f"[FOCUS REF] has_completed_focus references unknown '{fk}' in {srel}")

# Check localization_key in scripted_localisation
for slpath in glob.glob(os.path.join(ROOT, "common", "scripted_localisation", "*.txt")):
    srel = os.path.relpath(slpath, ROOT)
    with open(slpath, "r", encoding="utf-8-sig") as f:
        sltext = strip_comments(f.read())
    for km in re.finditer(r'\blocalization_key\s*=\s*(\S+)', sltext):
        lk = km.group(1)
        if lk not in loc_keys:
            errors.append(f"[LOC] Missing scripted_loc key '{lk}' in {srel}")

# Check scripted_gui references to GUI elements and focuses
sgui_widgets_known_parent_ok = set()
for sgpath in glob.glob(os.path.join(ROOT, "common", "scripted_guis", "*.txt")):
    sgrel = os.path.relpath(sgpath, ROOT)
    with open(sgpath, "r", encoding="utf-8-sig") as f:
        sgtext = strip_comments(f.read())
    for wm in re.finditer(r'\b([a-z0-9_]+)_(?:click_enabled|click|visible)\s*=', sgtext):
        wname = wm.group(1)
        if wname not in gui_elements:
            errors.append(f"[SGUI] Widget '{wname}' referenced in {sgrel} not found in any .gui file")

# 7. Cross-reference Event IDs, Scripted Effects, Scripted Triggers, and Missions
defined_events = set()
for epath in glob.glob(os.path.join(ROOT, "events", "*.txt")):
    with open(epath, "r", encoding="utf-8-sig") as f:
        for em in re.finditer(r'(?m)^\tid\s*=\s*([A-Za-z0-9_.]+)', strip_comments(f.read())):
            defined_events.add(em.group(1))

defined_effects = set()
for sepath in glob.glob(os.path.join(ROOT, "common", "scripted_effects", "*.txt")):
    with open(sepath, "r", encoding="utf-8-sig") as f:
        for sem in re.finditer(r'(?m)^([A-Za-z0-9_]+)\s*=\s*\{', strip_comments(f.read())):
            defined_effects.add(sem.group(1))

defined_triggers = set()
for stpath in glob.glob(os.path.join(ROOT, "common", "scripted_triggers", "*.txt")):
    with open(stpath, "r", encoding="utf-8-sig") as f:
        for stm in re.finditer(r'(?m)^([A-Za-z0-9_]+)\s*=\s*\{', strip_comments(f.read())):
            defined_triggers.add(stm.group(1))

defined_missions = set(re.findall(r'(?m)^\t(BERN_[a-zA-Z0-9_]+)\s*=\s*\{', dtext))

for spath in glob.glob(os.path.join(ROOT, "common", "**", "*.txt"), recursive=True) + glob.glob(os.path.join(ROOT, "events", "*.txt")):
    srel = os.path.relpath(spath, ROOT)
    with open(spath, "r", encoding="utf-8-sig") as f:
        stext = strip_comments(f.read())
    for ev_call in re.finditer(r'\bcountry_event\s*=\s*\{\s*id\s*=\s*([A-Za-z0-9_.]+)', stext):
        eid = ev_call.group(1)
        if eid.startswith(("bernkastel_events.", "bern_dom.", "bern_econ.", "bern_forpol.")) and eid not in defined_events:
            errors.append(f"[EVENT REF] Missing target event '{eid}' in {srel}")
    for eff_call in re.finditer(r'\b(BERN_[a-zA-Z0-9_]+_effect|BERN_initialize_catbox_matrix|BERN_recalculate_catbox_modifiers)\s*=\s*yes', stext):
        ef = eff_call.group(1)
        if ef not in defined_effects:
            errors.append(f"[EFFECT REF] Undefined scripted effect '{ef}' in {srel}")
    for mis_call in re.finditer(r'\b(?:activate_mission|has_active_mission|remove_mission)\s*=\s*(BERN_[a-zA-Z0-9_]+)', stext):
        ms = mis_call.group(1)
        if ms not in defined_missions:
            errors.append(f"[MISSION REF] Undefined mission '{ms}' in {srel}")
    for trg_call in re.finditer(r'\b(BERN_is_[a-zA-Z0-9_]+|BERN_has_[a-zA-Z0-9_]+|BERN_can_[a-zA-Z0-9_]+)\s*=\s*yes', stext):
        tr = trg_call.group(1)
        if tr not in defined_triggers:
            errors.append(f"[TRIGGER REF] Undefined scripted trigger '{tr}' in {srel}")

print("=" * 65)
print(f"BERNKASTEL SUBMOD VALIDATION SUMMARY")
print("=" * 65)
print(f"Focus count:        {len(focuses)}")
print(f"Sprites loaded:     {len(sprites)}")
print(f"Localization keys:  {len(loc_keys)}")
print(f"Errors:             {len(errors)}")
print(f"Warnings:           {len(warnings)}")
if errors:
    print("\n--- ERRORS ---")
    for e in errors:
        print("  ERROR:", e)
if warnings:
    print("\n--- WARNINGS ---")
    for w in warnings:
        print("  WARN:", w)
if errors:
    raise SystemExit(1)
print("\nVALIDATION PASSED WITH ZERO ERRORS!")
