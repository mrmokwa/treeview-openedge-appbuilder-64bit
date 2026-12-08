#!/usr/bin/env python3
"""Gera o instalador MSI do TreeView para AppBuilder 64-bit.

Uso (Linux, com wixl/msitools):
    python3 -I installer/build.py --oe 12.8 --versao 2.0.1

Le o codigo de oe<versao>/ (src, rcode ja compilado, compila.p) e os modelos
de installer/, troca os marcadores __OEVER__ etc. e gera
build/TreeViewAB64-OE<versao>-<versao do produto>.msi
"""
import argparse, base64, html, json, os, re, shutil, subprocess, sys, uuid

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INST = os.path.join(RAIZ, 'installer')
PRODUTO = 'TreeView para AppBuilder 64-bit'


def gid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'ab64/' + s)).upper()


def troca(texto, oe, versao):
    return (texto.replace('__OEVER_RX__', re.escape(oe).replace('\\.', '\\.'))
                 .replace('__OEVER_NODOT__', oe.replace('.', ''))
                 .replace('__OEVER__', oe)
                 .replace('__PRODVER__', versao))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--oe', default='12.8', help='versao do OpenEdge (pasta oe<versao>)')
    ap.add_argument('--versao', default='2.0.1', help='versao do produto (MSI)')
    a = ap.parse_args()
    oe, ver = a.oe, a.versao
    pasta_oe = os.path.join(RAIZ, 'oe' + oe)
    for need in ('src', 'rcode/adeuib/_rdwind.r', 'rcode/adeuib/_tv64.r', 'compila.p'):
        if not os.path.exists(os.path.join(pasta_oe, need)):
            sys.exit(f'Falta {pasta_oe}/{need}. Compile antes (veja docs/nova-versao-openedge.md).')

    saida = os.path.join(RAIZ, 'build', 'oe' + oe)
    stage = os.path.join(saida, 'files')
    shutil.rmtree(saida, ignore_errors=True)
    os.makedirs(stage)

    # arquivos instalados em C:\Program Files\TreeViewAB64
    for n in ('LEIAME.txt', 'LICENCA.txt'):
        t = troca(open(os.path.join(INST, 'files', n), encoding='utf-8').read(), oe, ver)
        open(os.path.join(stage, n), 'w', encoding='utf-8-sig', newline='\r\n').write(t)
    cmd = open(os.path.join(INST, 'files', 'treeview.cmd'), encoding='ascii').read().replace('\r\n', '\n')
    open(os.path.join(stage, 'treeview.cmd'), 'w', encoding='ascii', newline='\r\n').write(cmd)
    shutil.copy(os.path.join(RAIZ, 'LICENSE-Apache-2.0.txt'), stage)
    shutil.copy(os.path.join(INST, 'assets', 'treeview.ico'), stage)
    for item in ('src', 'rcode'):
        shutil.copytree(os.path.join(pasta_oe, item), os.path.join(stage, item))
    for n in ('compila.p', '_rdwind.diff'):
        if os.path.exists(os.path.join(pasta_oe, n)):
            shutil.copy(os.path.join(pasta_oe, n), stage)

    # telas (PowerShell WinForms) embutidas num custom action JScript
    b64 = lambda p: base64.b64encode(open(os.path.join(INST, 'assets', p), 'rb').read()).decode()
    ps = troca(open(os.path.join(INST, 'ps', 'setup.ps1'), encoding='utf-8').read(), oe, ver)
    ps = ps.replace('__PNG64__', b64('treeview64.png')).replace('__PNG48__', b64('treeview48.png')).replace('__ICO__', b64('treeview.ico'))
    js = 'var PS1 = ' + json.dumps(ps, ensure_ascii=True) + ';\n' + open(os.path.join(INST, 'telas.js'), encoding='ascii').read()
    js_path = os.path.join(saida, 'telas.js')
    open(js_path, 'w', encoding='ascii', newline='\r\n').write(js)

    comps = []

    def walk(rel, ind):
        out = []
        full = os.path.join(stage, rel)
        for name in sorted(os.listdir(full)):
            p = os.path.join(full, name)
            r = os.path.join(rel, name) if rel else name
            if os.path.isdir(p):
                did = 'd_' + re.sub(r'[^A-Za-z0-9_]', '_', r)
                out.append(f'{ind}<Directory Id="{did}" Name="{name}">')
                out += walk(r, ind + '  ')
                out.append(f'{ind}</Directory>')
            else:
                cid = 'c' + str(len(comps)); comps.append(cid)
                chave = 'tv/' + r if oe == '12.8' else f'tv{oe}/' + r
                out.append(f'{ind}<Component Id="{cid}" Guid="{gid(chave)}"><File Id="f{cid}" Name="{name}" Source="{p}" KeyPath="yes"/></Component>')
        return out

    tree = '\n'.join(walk('', '          '))
    compref = '\n'.join(f'      <ComponentRef Id="{c}"/>' for c in comps)
    upgrade = gid('upgrade') if oe == '12.8' else gid('upgrade/oe' + oe)
    wxs = open(os.path.join(INST, 'treeview.wxs.in'), encoding='utf-8').read()
    wxs = troca(wxs, oe, ver).replace('@UPGRADE@', upgrade).replace('@TREE@', tree).replace('@COMPREF@', compref) \
        .replace('@ICO@', os.path.join(INST, 'assets', 'treeview.ico')).replace('@JS@', js_path)
    wxs_path = os.path.join(saida, 'treeview.wxs')
    open(wxs_path, 'w', encoding='cp1252').write(wxs)

    msi = os.path.join(RAIZ, 'build', f'TreeViewAB64-OE{oe}-{ver}.msi')
    subprocess.check_call(['wixl', '-a', 'x64', '-o', msi, wxs_path])
    print('Gerado:', msi)


if __name__ == '__main__':
    main()
