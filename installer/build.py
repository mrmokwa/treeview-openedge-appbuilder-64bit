#!/usr/bin/env python3
"""Builds the TreeView for AppBuilder 64-bit MSI installer.

Usage (Linux, with wixl / msitools):
    python3 -I installer/build.py --oe 12.8 --version 2.1.4

Reads the code from oe<version>/ (src, pre-compiled rcode, compile.p) and the
templates in installer/, replaces the __OEVER__ / __PRODVER__ markers and
writes build/TreeViewAB64-OE<oe version>-<product version>.msi

Installer languages: one installer/lang/<code>.psd1 per language (two-letter
Windows UI language code, e.g. en, pt, es). English is the fallback. A license
text per language can be mapped in LICENSES below.
"""
import argparse, base64, json, os, re, shutil, subprocess, sys, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INST = os.path.join(ROOT, 'installer')
# language code -> license file shown on the license page (fallback: en)
LICENSES = {'en': 'LICENSE.txt', 'pt': 'LICENCA.txt'}


def gid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'ab64/' + s)).upper()


def fill(text, oe, ver):
    return (text.replace('__OEVER_RX__', oe.replace('.', '\\.'))
                .replace('__OEVER_NODOT__', oe.replace('.', ''))
                .replace('__OEVER__', oe)
                .replace('__PRODVER__', ver))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--oe', default='12.8', help='OpenEdge version (folder oe<version>)')
    ap.add_argument('--version', default='2.1.4', help='product (MSI) version')
    a = ap.parse_args()
    oe, ver = a.oe, a.version
    oe_dir = os.path.join(ROOT, 'oe' + oe)
    for need in ('src', 'rcode/adeuib/_rdwind.r', 'rcode/adeuib/_tv64.r', 'compile.p'):
        if not os.path.exists(os.path.join(oe_dir, need)):
            sys.exit(f'Missing {oe_dir}/{need}. Compile first (see docs/new-openedge-version.md).')

    out = os.path.join(ROOT, 'build', 'oe' + oe)
    stage = os.path.join(out, 'files')
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(stage)

    # files installed into C:\Program Files\TreeViewAB64
    for n in ('README.txt', 'LEIAME.txt', 'LICENSE.txt', 'LICENCA.txt'):
        t = fill(open(os.path.join(INST, 'files', n), encoding='utf-8').read(), oe, ver)
        open(os.path.join(stage, n), 'w', encoding='utf-8-sig', newline='\r\n').write(t)
    cmd = open(os.path.join(INST, 'files', 'treeview.cmd'), encoding='ascii').read().replace('\r\n', '\n')
    open(os.path.join(stage, 'treeview.cmd'), 'w', encoding='ascii', newline='\r\n').write(cmd)
    shutil.copy(os.path.join(ROOT, 'LICENSE-Apache-2.0.txt'), stage)
    shutil.copy(os.path.join(INST, 'assets', 'treeview.ico'), stage)
    for item in ('src', 'rcode'):
        shutil.copytree(os.path.join(oe_dir, item), os.path.join(stage, item))
    for n in ('compile.p', '_rdwind.diff'):
        if os.path.exists(os.path.join(oe_dir, n)):
            shutil.copy(os.path.join(oe_dir, n), stage)

    # installer screens: setup.ps1 + language tables + licenses, embedded in a JScript custom action
    langs = sorted(f[:-5] for f in os.listdir(os.path.join(INST, 'lang')) if f.endswith('.psd1'))
    if 'en' not in langs:
        sys.exit('installer/lang/en.psd1 is required (fallback language).')
    tables, lics = [], []
    for code in langs:
        body = fill(open(os.path.join(INST, 'lang', code + '.psd1'), encoding='utf-8').read(), oe, ver)
        body = '\n'.join(l for l in body.splitlines() if not l.lstrip().startswith('#'))
        tables.append(f"'{code}' = {body.strip()}")
        lic = LICENSES.get(code, LICENSES['en'])
        lic_text = fill(open(os.path.join(INST, 'files', lic), encoding='utf-8').read(), oe, ver).replace('\n', '\r\n')
        lics.append(f"'{code}' = '{base64.b64encode(lic_text.encode('utf-8')).decode()}'")
    b64 = lambda p: base64.b64encode(open(os.path.join(INST, 'assets', p), 'rb').read()).decode()
    ps = fill(open(os.path.join(INST, 'ps', 'setup.ps1'), encoding='utf-8').read(), oe, ver)
    ps = ps.replace('# __LANG_TABLES__', '\n'.join(tables)).replace('# __LICENSE_TABLES__', '\n'.join(lics))
    ps = ps.replace('__PNG64__', b64('treeview64.png')).replace('__PNG48__', b64('treeview48.png')).replace('__ICO__', b64('treeview.ico'))
    js = 'var PS1 = ' + json.dumps(ps, ensure_ascii=True) + ';\n' + open(os.path.join(INST, 'ui.js'), encoding='ascii').read()
    js_path = os.path.join(out, 'ui.js')
    open(js_path, 'w', encoding='ascii', newline='\r\n').write(js)
    open(os.path.join(out, 'setup.ps1'), 'w', encoding='utf-8-sig').write(ps)  # for inspection/testing

    comps = []

    def walk(rel, ind):
        res = []
        full = os.path.join(stage, rel)
        for name in sorted(os.listdir(full)):
            p = os.path.join(full, name)
            r = os.path.join(rel, name) if rel else name
            if os.path.isdir(p):
                did = 'd_' + re.sub(r'[^A-Za-z0-9_]', '_', r)
                res.append(f'{ind}<Directory Id="{did}" Name="{name}">')
                res += walk(r, ind + '  ')
                res.append(f'{ind}</Directory>')
            else:
                cid = 'c' + str(len(comps)); comps.append(cid)
                key = 'tv/' + r if oe == '12.8' else f'tv{oe}/' + r
                res.append(f'{ind}<Component Id="{cid}" Guid="{gid(key)}"><File Id="f{cid}" Name="{name}" Source="{p}" KeyPath="yes"/></Component>')
        return res

    tree = '\n'.join(walk('', '          '))
    compref = '\n'.join(f'      <ComponentRef Id="{c}"/>' for c in comps)
    upgrade = gid('upgrade') if oe == '12.8' else gid('upgrade/oe' + oe)
    wxs = open(os.path.join(INST, 'treeview.wxs.in'), encoding='utf-8').read()
    wxs = fill(wxs, oe, ver).replace('@UPGRADE@', upgrade).replace('@TREE@', tree).replace('@COMPREF@', compref) \
        .replace('@ICO@', os.path.join(INST, 'assets', 'treeview.ico')).replace('@JS@', js_path)
    wxs_path = os.path.join(out, 'treeview.wxs')
    open(wxs_path, 'w', encoding='cp1252').write(wxs)

    msi = os.path.join(ROOT, 'build', f'TreeViewAB64-OE{oe}-{ver}.msi')
    subprocess.check_call(['wixl', '-a', 'x64', '-o', msi, wxs_path])
    print('Built:', msi)


if __name__ == '__main__':
    main()
