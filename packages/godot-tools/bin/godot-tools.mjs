#!/usr/bin/env node
// Runs common Godot tasks for the Godot project in the current folder.
//
//   godot-tools check            import the project headlessly; fails on script errors
//   godot-tools test             check, then run res://tests/run_tests.gd headlessly
//   godot-tools open             open the project in the Godot editor
//   godot-tools export <preset> <output>
//   godot-tools android [output]  export a debug APK, install it on the USB phone, launch it
//
// Godot is found from the GODOT environment variable, then `godot` / `godot4` on PATH.
// adb is found from ANDROID_HOME, then the default Android Studio SDK, then PATH.

import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

function findGodot() {
  const candidates = [process.env.GODOT, 'godot', 'godot4'].filter(Boolean);
  for (const candidate of candidates) {
    const probe = spawnSync(candidate, ['--version'], { encoding: 'utf8' });
    if (probe.status === 0) return candidate;
  }
  console.error(
    'Godot 4 was not found. Put it on PATH as "godot" or set the GODOT environment variable ' +
      'to the full path of the Godot executable.',
  );
  process.exit(1);
}

function run(godot, args) {
  const result = spawnSync(godot, args, { stdio: 'inherit' });
  if (result.status !== 0) process.exit(result.status ?? 1);
}

const [command, ...rest] = process.argv.slice(2);

if (!existsSync('project.godot')) {
  console.error('Run godot-tools from a folder that contains project.godot.');
  process.exit(1);
}

// Godot's import exits 0 even when scripts fail to parse, so read its output.
function check(godot) {
  const result = spawnSync(godot, ['--headless', '--path', '.', '--import'], { encoding: 'utf8' });
  const output = `${result.stdout ?? ''}${result.stderr ?? ''}`;
  process.stdout.write(output);
  if (result.status !== 0 || /SCRIPT ERROR|Parse Error|Failed to load script/.test(output)) {
    console.error('godot-tools check: script errors found.');
    process.exit(1);
  }
}

function findAdb() {
  const sdks = [process.env.ANDROID_HOME, process.env.ANDROID_SDK_ROOT];
  if (process.env.LOCALAPPDATA) sdks.push(join(process.env.LOCALAPPDATA, 'Android', 'Sdk'));
  if (process.env.HOME) sdks.push(join(process.env.HOME, 'Library', 'Android', 'sdk'), join(process.env.HOME, 'Android', 'Sdk'));
  for (const sdk of sdks.filter(Boolean)) {
    const adb = join(sdk, 'platform-tools', process.platform === 'win32' ? 'adb.exe' : 'adb');
    if (existsSync(adb)) return adb;
  }
  return 'adb';
}

// Builds a debug APK signed with the debug keystore from Godot's editor settings,
// installs it over any previous copy, and starts it.
function android(godot, output) {
  check(godot);
  mkdirSync(dirname(output), { recursive: true });
  run(godot, ['--headless', '--path', '.', '--export-debug', 'Android', output]);

  const adb = findAdb();
  const list = spawnSync(adb, ['devices'], { encoding: 'utf8' });
  const devices = (list.stdout ?? '').split('\n').filter((line) => /\tdevice\s*$/.test(line));
  if (list.status !== 0 || devices.length === 0) {
    console.error(
      `Built ${output}, but no phone is connected. Turn on USB debugging ` +
        '(Settings > About phone > tap Build number 7 times, then Developer options > USB debugging), ' +
        'plug the phone in, accept the "Allow USB debugging" prompt, and run this again.',
    );
    process.exit(1);
  }
  run(adb, ['install', '-r', output]);
  const presets = readFileSync('export_presets.cfg', 'utf8');
  const name = /package\/unique_name="([^"]+)"/.exec(presets)?.[1];
  if (name) run(adb, ['shell', 'monkey', '-p', name, '-c', 'android.intent.category.LAUNCHER', '1']);
}

const godot = findGodot();

switch (command) {
  case 'check':
    check(godot);
    break;
  case 'test':
    check(godot);
    run(godot, ['--headless', '--path', '.', '-s', 'res://tests/run_tests.gd']);
    break;
  case 'open':
    run(godot, ['--editor', '--path', '.']);
    break;
  case 'export': {
    const [preset, output] = rest;
    if (!preset || !output) {
      console.error('Usage: godot-tools export <preset name> <output file>');
      process.exit(1);
    }
    check(godot);
    run(godot, ['--headless', '--path', '.', '--export-release', preset, output]);
    break;
  }
  case 'android':
    android(godot, rest[0] ?? 'build/debug.apk');
    break;
  default:
    console.error('Usage: godot-tools <check | test | open | export <preset> <output> | android [output]>');
    process.exit(1);
}
