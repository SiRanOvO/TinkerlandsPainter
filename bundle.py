"""Build one main script with optional content. Standard library and local helpers only."""
import json
from pathlib import Path
import re
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
from zlib import crc32
from siranlib import LANGUAGES, check_version, script_record, verify_package

METADATA = 'siranlib.json'

# Order is also the link order. An explicit selection is independent of the old
# services flag. Shared clients use the provider for the corresponding GML.
STANDALONE = ('widgets', 'panel', 'events', 'records', 'items', 'content', 'equipment')
SHARED = ('events', 'records', 'items', 'contracts', 'effects', 'content', 'equipment')
EQUIPMENT_FILES = ('equipment.py', 'equipment_native.py', 'equipment-layout.json')


def project_modules(config):
    shared = 'requires' in config
    supported = SHARED if shared else STANDALONE
    pinyin = config.get('pinyin', False)
    if type(pinyin) is not bool or type(config.get('services', False)) is not bool:
        raise ValueError('pinyin and services must be booleans')
    if shared and pinyin:
        raise ValueError('Use the standalone template for the pinyin search panel.')
    if 'modules' not in config:
        return supported if config.get('services') else ('widgets',)
    names = config['modules']
    if not isinstance(names, list) or not all(isinstance(n, str) for n in names):
        raise ValueError('modules must be an array of module names')
    selected = set(names)
    if len(selected) != len(names):
        raise ValueError('Duplicate module in modules')
    for name in names:
        if name not in supported:
            mode = 'shared' if shared else 'standalone'
            raise ValueError(f'Unknown or unsupported {mode} module {name!r}. Choose from {", ".join(supported)}')
    if 'equipment' in selected:
        selected.add('content')
        if shared:
            selected.update(('effects', 'events'))  # hit callbacks advance and emit
    if 'panel' in selected:
        selected.update(('widgets', 'events'))  # keyboard notices and timing
    if pinyin:
        selected.add('widgets')
    if 'items' in selected and not shared:
        selected.add('events')  # BagChange emits bag.change
    return tuple(name for name in supported if name in selected)


def script_names(modules, pinyin):
    if pinyin:
        yield 'pinyin_data.gml'
    for name in modules:
        if name not in ('content', 'equipment'):
            yield name + '.gml'


def selection(config, modules):
    # Some generated files have different contents for the same filename.
    # Compare the actual expansion, so reordering declarations needs no refresh.
    return (config['prefix'], 'requires' in config, config.get('pinyin', False), modules)


SYNCED_SELECTION = ('painter', False, False, ('widgets', 'records'))


def build_modules(config):
    modules = project_modules(config)
    expected = selection(config, modules) if 'modules' in config else None
    if SYNCED_SELECTION != expected:
        raise ValueError('Module selection changed. Run sync.py --starter PATH --write before rebuilding.')
    return modules


def registration_id(kind, key):
    """Stable positive loader number in the 24-bit exact integer range."""
    return 0x800000 | (crc32(f'{kind}:{key}'.encode('ascii')) & 0x7fffff)


def parts(version):
    check_version(version)
    return [int(x) for x in version.split('.')]


def check_module_calls(prefix, source):
    """Catch direct calls left in main.gml when a module is removed."""
    code = re.sub(r'''//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*' ''', ' ', source, flags=re.S | re.X)
    name = re.escape(prefix) + r'_\w+'
    functions = set(re.findall(r'\bfunction\s+(' + name + r')\s*\(', code))
    calls = set(re.findall(r'(?<![.\w])(' + name + r')\s*\(', code))
    # A callback can also arrive through a parameter or be assigned locally.
    for signature in re.findall(r'\bfunction\s*\w*\s*\(([^)]*)\)', code):
        functions.update(re.findall(r'(?:^|,)\s*(' + name + r')\b', signature))
    assigned = set(re.findall(r'\b(' + name + r')\s*=(?!=)', code))
    missing = sorted(calls - functions - assigned)
    if missing:
        raise ValueError('Missing functions: ' + ', '.join(missing) +
                         '. Check src/main.gml and modules, then run sync.py --starter PATH --write.')


def write_bundle(output, prefix, version, script_id, source, *, content=None, license_text=None, manifest=None,
                 modules=None):
    if SYNCED_SELECTION is not None:
        if modules is None:
            raise ValueError('This build.py does not select modules. Merge the SDK starter/build.py.in changes first.')
        check_module_calls(prefix, source)
    check_version(version)
    key = prefix + '@main'
    member = f'scripts/{key}.json'
    entries = {lang: b'{}' for lang in LANGUAGES}
    entries.update(content or {})
    notice = 'LICENSE' if prefix == 'siranlib' else 'third_party/LICENSE-SiRanLib.txt'
    entries['LICENSE-SiRanLib.txt'] = (Path(__file__).resolve().parent / notice).read_bytes()
    scripts = {}
    for name, raw in entries.items():
        if name.startswith('scripts/'):
            record = json.loads(raw)
            if name == member or name != 'scripts/'+record['key']+'.json':
                raise ValueError(f'Conflicting script {name}')
            scripts[name] = record['code'].replace('#$#', ',').replace('%$%', '"')
    scripts[member] = source
    entries[member] = json.dumps(script_record(key, script_id, source), ensure_ascii=False).encode('utf-8')
    if license_text is not None:
        entries['LICENSE-pypinyin.txt'] = license_text
    if manifest is not None:
        entries[METADATA] = json.dumps(dict(prefix=prefix, version=version, **manifest)).encode('utf-8')
    output.parent.mkdir(parents=True, exist_ok=True)
    temp = NamedTemporaryFile(dir=output.parent, suffix='.tmp', delete=False)
    staged = Path(temp.name)
    try:
        with temp, ZipFile(temp, 'w') as archive:
            archive.comment = f'{prefix} {version}'.encode()
            for name, payload in entries.items():
                archive.writestr(ZipInfo(name), payload, compress_type=ZIP_DEFLATED)
        with ZipFile(staged) as archive:
            verify_package(archive, scripts)
        staged.replace(output)
    finally:
        staged.unlink(missing_ok=True)
    return output
