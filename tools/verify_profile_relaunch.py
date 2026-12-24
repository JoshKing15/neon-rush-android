#!/usr/bin/env python3
"""Verify v0.4-format saves survive migration and a separate Godot process."""
import argparse
from datetime import date
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default='godot')
    parser.add_argument('--output', type=Path, default=ROOT / 'reports' / 'profile-relaunch')
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    # Matches schema/skin names/mission targets in v0.4 commit a8c4f7a.
    original = {'version': 1, 'best': 4321, 'wallet': 87, 'owned': [0, 1, 3],
                'selected': 3, 'day': date.today().isoformat(),
                'progress': [12, 36, 7], 'claimed': [True, False, False]}
    with tempfile.TemporaryDirectory(prefix='neon-profile-relaunch-') as tmp:
        temp = Path(tmp)
        project = temp / 'project'
        project.mkdir()
        for folder in ('scripts', 'scenes', 'assets', 'tests'):
            shutil.copytree(ROOT / folder, project / folder)
        cfg = (ROOT / 'project.godot').read_text(encoding='utf-8')
        (project / 'project.godot').write_text(cfg.replace('config/name="Neon Rush"',
            'config/name="Neon Rush Profile QA"'), encoding='utf-8')
        env = dict(os.environ, NEON_RUSH_QA_SILENT='1')
        for name in ('XDG_DATA_HOME', 'XDG_CONFIG_HOME', 'XDG_CACHE_HOME', 'APPDATA', 'LOCALAPPDATA'):
            path = temp / name
            path.mkdir()
            env[name] = str(path)
        godot = str(Path(args.godot).resolve()) if Path(args.godot).is_file() else args.godot
        def run(name, flags):
            result = subprocess.run([godot, '--headless', '--audio-driver', 'Dummy', '--path', str(project), *flags],
                                    cwd=project, env=env, capture_output=True, text=True, timeout=120)
            log = result.stdout + '\n' + result.stderr
            (output / f'{name}.log').write_text(log, encoding='utf-8')
            print(log.strip())
            if result.returncode or any(line.lstrip().startswith(('ERROR:', 'SCRIPT ERROR:', 'FATAL:')) for line in log.splitlines()):
                raise SystemExit(f'{name} failed; see {output}')
        run('import', ['--import'])
        # Resolve actual user-data directory through Godot instead of guessing platform paths.
        (project / 'qa_path.gd').write_text('extends SceneTree\nfunc _initialize():\n\tprint("QA_USER_PATH=" + OS.get_user_data_dir())\n\tquit()\n', encoding='utf-8')
        run('path', ['--script', 'res://qa_path.gd'])
        user_path = Path(next(line.split('=', 1)[1] for line in (output / 'path.log').read_text().splitlines() if line.startswith('QA_USER_PATH='))).resolve()
        if not user_path.is_relative_to(temp.resolve()):
            raise SystemExit('Refusing to write outside isolated save directory')
        user_path.mkdir(parents=True, exist_ok=True)
        profile = user_path / 'neon_rush_profile_v1.json'
        profile.write_text(json.dumps(original), encoding='utf-8')
        legacy_best = user_path / 'neon_rush.save'
        legacy_best.write_bytes(struct.pack('<I', original['best']))
        (output / 'before.json').write_text(json.dumps(original, indent=2), encoding='utf-8')
        for phase in ('migrate', 'relaunch'):
            run(phase, ['--quit-after', '600', '--script', 'res://tests/profile_relaunch.gd', '--', f'--phase={phase}'])
            log = (output / f'{phase}.log').read_text()
            if log.count('PROFILE PASS:') != (6 if phase == 'migrate' else 8) or 'PROFILE FAIL:' in log:
                raise SystemExit(f'{phase} incomplete or failed')
            saved = json.loads(profile.read_text(encoding='utf-8'))
            assert all(saved[k] == v for k, v in original.items()), 'Legacy fields changed'
            assert legacy_best.read_bytes() == struct.pack('<I', original['best']), 'Legacy best file changed'
            (output / f'{phase}.json').write_text(json.dumps(saved, indent=2), encoding='utf-8')
        assert (output / 'migrate.json').read_bytes() == (output / 'relaunch.json').read_bytes(), 'Relaunch altered save'
    print('PASS: v0.4-format save migrated; separate process relaunched with all legacy and new fields preserved.')


if __name__ == '__main__':
    main()
