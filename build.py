"""Build this mod with the included helpers and Python's standard library."""
import argparse
import json
import sys
from pathlib import Path
from bundle import build_modules, parts, registration_id, script_names, write_bundle

ROOT = Path(__file__).resolve().parent
VERSION = '1.0.0'
CONFIG = json.loads((ROOT / 'siranlib.json').read_text(encoding='utf-8'))
PREFIX = CONFIG['prefix']
PINYIN = CONFIG.get('pinyin', False)
KEY = PREFIX + '@main'
SCRIPT_ID = registration_id('script', KEY)


def build(destination, mods=()):
    selected = build_modules(CONFIG)
    output = destination / f'{PREFIX}_{VERSION}.zip'
    refs = {}
    needs = None
    if 'requires' in CONFIG:
        from dependencies import check_api, library_minimum
        needs = check_api(CONFIG.get('needsApi', []))
    content, registration = {}, ''
    if 'content' in selected:
        from content import compile_content
        content, registration = compile_content(ROOT, PREFIX, SCRIPT_ID, references=refs, required_api=needs,
                                                equipment='equipment' in selected)
    elif (ROOT/'src/content.json').exists():
        raise ValueError('src/content.json needs the content module. Run sync.py --starter PATH --write after adding it.')
    manifest = {'itemRefs': refs} if refs else {}
    if refs:
        if mods:
            from dependencies import check_references
            check_references(refs, mods, output)
        else:
            print('External items unchecked (use --mods DIR or --mods ZIP): ' +
                  ', '.join(sorted({key for items in refs.values() for key in items})), file=sys.stderr)
    if 'requires' in CONFIG:
        required = library_minimum(CONFIG['requires'])
        manifest['requires'] = CONFIG['requires']
        if needs:
            manifest['needsApi'] = needs
        link = (ROOT/'src/dependency.gml').read_text(encoding='utf-8')
        if needs and '[] // @NEEDS_API@' not in link:
            raise ValueError('Update src/dependency.gml with sync.py before requiring specific APIs')
        if 'modules' in CONFIG:
            for api in needs:
                method = api[0].upper() + api[1:]
                if f'function {PREFIX}_{method}(' not in link:
                    raise ValueError(f'Missing shared API {api}. Check modules and run sync.py --starter PATH --write.')
        if 'advanceEffect' in needs and f'function {PREFIX}_AdvanceEffect(' not in link:
            raise ValueError('Update src/dependency.gml with sync.py before using equipment triggers')
        link = link.replace('[] // @NEEDS_API@', json.dumps(needs))
        link = link.replace('@PARTS@', json.dumps(parts(required))).replace('@REQUIRED@', required)
        # Content is initialized by the owning mod before the optional service link checks readiness.
        source = (registration+'\n' if registration else '') + link + '\n' + (ROOT/'src/main.gml').read_text(encoding='utf-8')
        return write_bundle(output, PREFIX, VERSION, SCRIPT_ID, source, content=content, manifest=manifest,
                            modules=selected)
    names = [*script_names(selected, PINYIN), 'canvas.gml', 'editor.gml', 'draw.gml', 'main.gml']
    source = chr(10).join((ROOT / 'src' / n).read_text(encoding='utf-8') for n in names)
    if registration:
        source += chr(10) + registration
    license_text = (ROOT/'third_party/LICENSE-pypinyin.txt').read_bytes() if PINYIN else None
    return write_bundle(output, PREFIX, VERSION, SCRIPT_ID, source, content=content, license_text=license_text,
                        manifest=manifest or None, modules=selected)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out-dir', type=Path, default=ROOT)
    parser.add_argument('--mods', type=Path, action='append', help='Check recipe inputs and outputs against a ZIP or mods folder. Repeat for multiple sources.')
    args = parser.parse_args()
    try:
        print(build(args.out_dir, args.mods))
    except (FileNotFoundError, ModuleNotFoundError) as exc:
        raise SystemExit(f'{exc}. Check your project and run sync.py --starter PATH --write.') from exc
    except ValueError as exc:
        raise SystemExit(str(exc)) from exc
