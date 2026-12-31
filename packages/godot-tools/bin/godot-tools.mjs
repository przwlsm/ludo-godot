#!/usr/bin/env node
// Runs common Godot tasks for the Godot project in the current folder.
//
//   godot-tools sync             copy shared addons (e.g. packages/godot-kit) into addons/
//   godot-tools check            import the project headlessly; fails on script errors
//   godot-tools test             check, then run res://tests/run_tests.gd headlessly
//   godot-tools script <res path> [args]  check, then run one SceneTree script headlessly
//   godot-tools open             open the project in the Godot editor
//   godot-tools export <preset> <output>   a Gradle preset also installs android/build first
//   godot-tools android [output]  export a debug APK, install it on the USB phone, launch it
//
// Every command syncs first, so a game always builds against the current shared code.
// Godot is found from the GODOT environment variable, then `godot` / `godot4` on PATH, then
// %LOCALAPPDATA%\Programs\Godot. One older than the project's config/features version is skipped.
// adb is found from ANDROID_HOME, then the default Android Studio SDK, then PATH.

import { spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, relative } from 'node:path';

// The Godot version the project was made with ("4.7"), from project.godot's
// config/features. An older Godot misreads newer APIs as script errors.
function projectVersion() {
  const text = existsSync('project.godot') ? readFileSync('project.godot', 'utf8') : '';
  const match = text.match(/config\/features=PackedStringArray\("(\d+)\.(\d+)"/);
  return match ? [Number(match[1]), Number(match[2])] : null;
}

// Console builds installed in the usual Windows folder, newest first
// (%LOCALAPPDATA%\Programs\Godot and one folder below it).
function installedGodots() {
  const root = process.env.LOCALAPPDATA ? join(process.env.LOCALAPPDATA, 'Programs', 'Godot') : '';
  if (!root || !existsSync(root)) return [];
  const found = [];
  const scan = (dir, depth) => {
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      const path = join(dir, entry.name);
      if (entry.isDirectory() && depth < 1) scan(path, depth + 1);
      else if (/^Godot_v4[\w.-]*_console\.exe$/i.test(entry.name)) found.push(path);
    }
  };
  scan(root, 0);
  return found.sort().reverse();
}

function findGodot() {
  const wanted = projectVersion();
  const candidates = [process.env.GODOT, 'godot', 'godot4', ...installedGodots()].filter(Boolean);
  const tooOld = [];
  for (const candidate of candidates) {
    const probe = spawnSync(candidate, ['--version'], { encoding: 'utf8' });
    if (probe.status !== 0) continue;
    const [major, minor] = (probe.stdout.match(/^(\d+)\.(\d+)/) ?? []).slice(1).map(Number);
    if (wanted && (major < wanted[0] || (major === wanted[0] && minor < wanted[1]))) {
      tooOld.push(`${candidate} (${probe.stdout.trim()})`);
      continue;
    }
    if (tooOld.length) console.warn(`Skipped an older Godot: ${tooOld.join(', ')}`);
    return candidate;
  }
  const need = wanted ? `Godot ${wanted.join('.')} or newer` : 'Godot 4';
  console.error(
    `${need} was not found. Put it on PATH as "godot" or set the GODOT environment variable ` +
      'to the full path of the Godot executable.' +
      (tooOld.length ? `\nToo old for this project: ${tooOld.join(', ')}` : ''),
  );
  process.exit(1);
}

// Gradle runs without its background daemon: a daemon inherits Godot's console
// and keeps the export command from ever returning.
function run(godot, args) {
  const env = { ...process.env, GRADLE_OPTS: `${process.env.GRADLE_OPTS ?? ''} -Dorg.gradle.daemon=false`.trim() };
  const result = spawnSync(godot, args, { stdio: 'inherit', env });
  if (result.status !== 0) process.exit(result.status ?? 1);
}

// True when the named preset builds through Gradle (needed for Play's AAB).
function usesGradle(preset) {
  const presets = existsSync('export_presets.cfg') ? readFileSync('export_presets.cfg', 'utf8') : '';
  const sections = presets.split(/^\[preset\.\d+\]$/m);
  const section = sections.find((s) => s.includes(`name="${preset}"`)) ?? '';
  return /gradle_build\/use_gradle_build=true/.test(section);
}

// The Gradle template (android/build) is generated, not committed.
function androidTemplate(preset) {
  return usesGradle(preset) && !existsSync('android/build') ? ['--install-android-build-template'] : [];
}

const [command, ...rest] = process.argv.slice(2);

if (!existsSync('project.godot')) {
  console.error('Run godot-tools from a folder that contains project.godot.');
  process.exit(1);
}

// Loads every script in the project. The import alone never parses a class
// script that no scene uses, so a broken one would slip through.
const LOAD_ALL = `extends SceneTree

const SKIP := [".godot", ".git", "android", "build", "node_modules"]


func _initialize() -> void:
	var failed := 0
	var paths: Array[String] = []
	_walk("res://", paths)
	for path in paths:
		var script = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if script == null:
			failed += 1
			printerr("godot-tools check: could not load %s" % path)
	print("godot-tools check: loaded %d scripts" % (paths.size() - failed))
	quit(1 if failed > 0 else 0)


func _walk(dir: String, found: Array[String]) -> void:
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not SKIP.has(sub):
			_walk(dir.path_join(sub), found)
`;

// Godot exits 0 even when scripts fail to parse, so read its output too.
function check(godot) {
  const steps = [['--headless', '--path', '.', '--import']];
  const checker = join('.godot', 'godot-tools', 'load_all.gd');
  mkdirSync(dirname(checker), { recursive: true });
  writeFileSync(checker, LOAD_ALL);
  steps.push(['--headless', '--path', '.', '-s', 'res://.godot/godot-tools/load_all.gd']);
  for (const args of steps) {
    const result = spawnSync(godot, args, { encoding: 'utf8' });
    const output = `${result.stdout ?? ''}${result.stderr ?? ''}`;
    process.stdout.write(output);
    if (result.status !== 0 || /SCRIPT ERROR|Parse Error|Failed to load script/.test(output)) {
      console.error('godot-tools check: script errors found.');
      process.exit(1);
    }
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
  run(godot, ['--headless', '--path', '.', ...androidTemplate('Android'), '--export-debug', 'Android', output]);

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

// Godot only loads files inside the project folder, so shared GDScript is copied in.
// A workspace package opts in with "godot": { "addon": "<folder>" } in its package.json;
// <folder> is copied to addons/<folder> (gitignored). Edit the package, never the copy.
function syncAddons() {
  if (!existsSync('package.json')) return;
  const manifest = JSON.parse(readFileSync('package.json', 'utf8'));
  const require = createRequire(join(process.cwd(), 'package.json'));
  const names = Object.keys({ ...manifest.dependencies, ...manifest.devDependencies });
  for (const name of names) {
    let manifestPath;
    try {
      manifestPath = require.resolve(`${name}/package.json`);
    } catch {
      continue;
    }
    const addon = JSON.parse(readFileSync(manifestPath, 'utf8')).godot?.addon;
    if (!addon) continue;
    const source = join(dirname(manifestPath), addon);
    const target = join('addons', addon);
    rmSync(target, { recursive: true, force: true });
    cpSync(source, target, { recursive: true });
    writeFileSync(
      join(target, 'GENERATED.txt'),
      `Copied from ${relative(process.cwd(), source)} by godot-tools sync.\n` +
        'Do not edit here: change the package, then run any godot-tools command.\n',
    );
  }
}

if (command === 'sync') {
  syncAddons();
  process.exit(0);
}
syncAddons();

const godot = findGodot();

switch (command) {
  case 'check':
    check(godot);
    break;
  case 'test':
    check(godot);
    run(godot, ['--headless', '--path', '.', '-s', 'res://tests/run_tests.gd']);
    break;
  case 'script': {
    if (!rest[0]) {
      console.error('Usage: godot-tools script <res://path/to/script.gd>');
      process.exit(1);
    }
    check(godot);
    // Anything after the script path reaches it as OS.get_cmdline_user_args().
    run(godot, ['--headless', '--path', '.', '-s', rest[0], ...(rest.length > 1 ? ['--', ...rest.slice(1)] : [])]);
    break;
  }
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
    mkdirSync(dirname(output), { recursive: true });
    run(godot, ['--headless', '--path', '.', ...androidTemplate(preset), '--export-release', preset, output]);
    break;
  }
  case 'android':
    android(godot, rest[0] ?? 'build/debug.apk');
    break;
  default:
    console.error('Usage: godot-tools <sync | check | test | script <path> | open | export <preset> <output> | android [output]>');
    process.exit(1);
}
