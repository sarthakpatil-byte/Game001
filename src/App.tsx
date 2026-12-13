import { useMemo, useState } from 'react';
import { Check, Copy, FileCode2, FolderTree, Search, Smartphone, Terminal } from 'lucide-react';

const RAW_GODOT_FILES = import.meta.glob('/godot_client/**/*', {
  query: '?raw',
  import: 'default',
  eager: true,
}) as Record<string, string>;

interface ProjectFile {
  path: string;
  name: string;
  group: string;
  extension: string;
  content: string;
  lineCount: number;
}

type CategoryFilter = 'all' | 'scripts' | 'scenes' | 'config';
type ActiveView = 'files' | 'architecture';

function classifyGroup(relativePath: string): string {
  const parts = relativePath.split('/');
  if (parts.length <= 1) return 'root';
  if (parts[0] === 'scripts' && parts.length >= 3) return `scripts/${parts[1]}`;
  if (parts[0] === 'scenes' && parts.length >= 3) return `scenes/${parts[1]}`;
  return parts[0];
}

function classifyCategory(file: ProjectFile): CategoryFilter {
  if (file.extension === 'gd') return 'scripts';
  if (file.extension === 'tscn') return 'scenes';
  return 'config';
}

const ARCHITECTURE_MODULES = [
  {
    module: 'GameStateManager',
    path: 'scripts/autoload/game_state_manager.gd',
    responsibility: 'State machine (BOOT, PLAYING, PAUSED, INSPECTING, GAME_OVER), evidence tracking, room state, and SessionMode hooks for future authoritative server integration.',
  },
  {
    module: 'GraphicsSettings',
    path: 'scripts/autoload/graphics_settings.gd',
    responsibility: 'Android Low / Medium / High presets, bilinear 3D render scaling (50%–100%), shadow atlas sizing, MSAA, and WorldEnvironment post-processing toggles.',
  },
  {
    module: 'AudioManager',
    path: 'scripts/autoload/audio_manager.gd',
    responsibility: 'Configures Master, Ambient, and SFX buses and generates procedural WAV streams for room drone, footsteps, flashlight click, switch snap, door creak, and pickup chime.',
  },
  {
    module: 'InputProvider',
    path: 'scripts/input/input_provider.gd',
    responsibility: 'Decouples gameplay actions from hardware by unifying desktop keyboard/mouse capture with multi-touch VirtualJoystick and TouchControlsController inputs.',
  },
  {
    module: 'PlayerController & CameraController',
    path: 'scripts/player/player_controller.gd',
    responsibility: 'CharacterBody3D movement with isolated apply_movement() simulation, crouch collision resizing, camera eye-height smoothing, head-bob, and footstep cadence.',
  },
  {
    module: 'Equipment & Flashlight',
    path: 'scripts/equipment/flashlight_equipment.gd',
    responsibility: 'Reusable EquipmentItem / EquipmentManager slot architecture driving SpotLight3D beam, lens emission, and quality-aware shadow casting.',
  },
  {
    module: 'Interaction Framework',
    path: 'scripts/interaction/interaction_raycast.gd',
    responsibility: 'Camera RayCast3D over Layer 1 + Layer 3 (wall-occluded) targeting reusable Interactable nodes: DoorInteractable, LightSwitchInteractable, and EvidenceInteractable.',
  },
  {
    module: 'TouchControls & VirtualJoystick',
    path: 'scripts/ui/virtual_joystick.gd',
    responsibility: 'Multi-touch finger index tracking for concurrent left-thumb analog movement, right-half camera drag rotation, and button-excluded action pads.',
  },
];

export default function App() {
  const files = useMemo<ProjectFile[]>(() => {
    return Object.entries(RAW_GODOT_FILES)
      .map(([fullPath, content]) => {
        const relativePath = fullPath.replace(/^\/godot_client\//, '');
        const segments = relativePath.split('/');
        const name = segments[segments.length - 1] ?? relativePath;
        const extIndex = name.lastIndexOf('.');
        const extension = extIndex >= 0 ? name.slice(extIndex + 1).toLowerCase() : 'txt';
        return {
          path: relativePath,
          name,
          group: classifyGroup(relativePath),
          extension,
          content,
          lineCount: content.split('\n').length,
        };
      })
      .sort((a, b) => a.path.localeCompare(b.path));
  }, []);

  const [activeView, setActiveView] = useState<ActiveView>('files');
  const [category, setCategory] = useState<CategoryFilter>('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedPath, setSelectedPath] = useState<string>(() => {
    const readme = files.find((f) => f.path === 'README.md');
    return readme ? readme.path : files[0]?.path ?? '';
  });
  const [copiedPath, setCopiedPath] = useState<string | null>(null);

  const filteredFiles = useMemo(() => {
    const query = searchQuery.trim().toLowerCase();
    return files.filter((file) => {
      if (category !== 'all' && classifyCategory(file) !== category) {
        return false;
      }
      if (!query) return true;
      return file.path.toLowerCase().includes(query) || file.group.toLowerCase().includes(query);
    });
  }, [files, category, searchQuery]);

  const selectedFile = useMemo(() => {
    return files.find((f) => f.path === selectedPath) ?? filteredFiles[0] ?? files[0];
  }, [files, filteredFiles, selectedPath]);

  const totalLines = useMemo(() => {
    return files.reduce((sum, f) => sum + f.lineCount, 0);
  }, [files]);

  const scriptCount = useMemo(() => files.filter((f) => f.extension === 'gd').length, [files]);
  const sceneCount = useMemo(() => files.filter((f) => f.extension === 'tscn').length, [files]);

  const handleCopyFile = async () => {
    if (!selectedFile) return;
    try {
      await navigator.clipboard.writeText(selectedFile.content);
      setCopiedPath(selectedFile.path);
      window.setTimeout(() => setCopiedPath(null), 1800);
    } catch {
      // Clipboard unavailable in restricted context
    }
  };

  return (
    <div className="min-h-screen bg-[#0B1120] text-slate-100 flex flex-col">
      {/* Top Bar: 3-zone contract */}
      <header className="h-14 border-b border-slate-800/90 bg-[#0F172A] px-6 flex items-center justify-between gap-8 shrink-0">
        <span className="text-base font-semibold tracking-tight text-slate-100 whitespace-nowrap shrink-0">
          Paranormal Investigation Client
        </span>

        <nav className="flex items-center gap-6 text-sm font-medium">
          <button
            type="button"
            onClick={() => setActiveView('files')}
            className={`py-1 transition-colors whitespace-nowrap shrink-0 ${
              activeView === 'files'
                ? 'text-sky-400 border-b border-sky-400'
                : 'text-slate-400 hover:text-slate-100'
            }`}
          >
            Source Explorer
          </button>
          <button
            type="button"
            onClick={() => setActiveView('architecture')}
            className={`py-1 transition-colors whitespace-nowrap shrink-0 ${
              activeView === 'architecture'
                ? 'text-sky-400 border-b border-sky-400'
                : 'text-slate-400 hover:text-slate-100'
            }`}
          >
            Architecture &amp; Export
          </button>
        </nav>

        <div className="flex items-center gap-3 shrink-0">
          <button
            type="button"
            onClick={handleCopyFile}
            disabled={!selectedFile || activeView !== 'files'}
            className="inline-flex items-center gap-2 px-3.5 py-1.5 text-xs font-medium rounded-md bg-sky-600 hover:bg-sky-500 disabled:opacity-40 disabled:pointer-events-none text-white transition-colors whitespace-nowrap shrink-0"
          >
            {copiedPath === selectedFile?.path ? (
              <>
                <Check className="w-3.5 h-3.5" />
                <span>Copied</span>
              </>
            ) : (
              <>
                <Copy className="w-3.5 h-3.5" />
                <span>Copy File</span>
              </>
            )}
          </button>
        </div>
      </header>

      {/* Main Content */}
      {activeView === 'files' ? (
        <div className="flex-1 flex min-h-0 flex-col lg:flex-row">
          {/* Sidebar */}
          <aside className="w-full lg:w-80 border-b lg:border-b-0 lg:border-r border-slate-800 bg-[#0F172A] flex flex-col shrink-0">
            <div className="p-4 border-b border-slate-800 space-y-3">
              <div className="flex items-center justify-between text-xs text-slate-400 tabular-nums">
                <span>godot_client/</span>
                <span>
                  {files.length} files · {totalLines} lines
                </span>
              </div>

              <div className="relative">
                <Search className="w-4 h-4 text-slate-500 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Filter scripts or scenes..."
                  className="w-full pl-9 pr-3 py-2 text-xs bg-[#0B1120] border border-slate-800 rounded-md text-slate-100 placeholder:text-slate-500 focus:outline-none focus:border-sky-500"
                />
              </div>

              <div className="grid grid-cols-4 gap-1 p-1 bg-[#0B1120] border border-slate-800 rounded-md">
                {(['all', 'scripts', 'scenes', 'config'] as CategoryFilter[]).map((tab) => (
                  <button
                    key={tab}
                    type="button"
                    onClick={() => setCategory(tab)}
                    className={`py-1.5 px-2 text-xs font-medium rounded capitalize transition-colors whitespace-nowrap shrink-0 ${
                      category === tab
                        ? 'bg-slate-800 text-slate-100'
                        : 'text-slate-400 hover:text-slate-200'
                    }`}
                  >
                    {tab}
                  </button>
                ))}
              </div>
            </div>

            <div className="flex-1 overflow-y-auto p-2 space-y-0.5 max-h-64 lg:max-h-none">
              {filteredFiles.length === 0 ? (
                <div className="p-6 text-center space-y-2">
                  <p className="text-xs text-slate-400">No files match &ldquo;{searchQuery}&rdquo;.</p>
                  <button
                    type="button"
                    onClick={() => {
                      setSearchQuery('');
                      setCategory('all');
                    }}
                    className="text-xs text-sky-400 hover:underline"
                  >
                    Clear filter
                  </button>
                </div>
              ) : (
                filteredFiles.map((file) => {
                  const isSelected = selectedFile?.path === file.path;
                  return (
                    <button
                      key={file.path}
                      type="button"
                      onClick={() => setSelectedPath(file.path)}
                      className={`w-full text-left px-3 py-2 rounded-md flex items-center justify-between gap-2 transition-colors ${
                        isSelected
                          ? 'bg-slate-800 text-slate-100'
                          : 'text-slate-400 hover:bg-slate-800/50 hover:text-slate-200'
                      }`}
                    >
                      <div className="min-w-0 flex items-center gap-2">
                        <FileCode2 className="w-3.5 h-3.5 shrink-0 text-slate-500" />
                        <span className="text-xs font-mono truncate">{file.path}</span>
                      </div>
                      <span className="text-[11px] font-mono text-slate-500 tabular-nums shrink-0">
                        {file.lineCount}L
                      </span>
                    </button>
                  );
                })
              )}
            </div>
          </aside>

          {/* Code Viewer */}
          <main className="flex-1 min-w-0 flex flex-col bg-[#0B1120]">
            {selectedFile ? (
              <>
                <div className="px-6 py-3 border-b border-slate-800 bg-[#0F172A]/60 flex items-center justify-between gap-4">
                  <div className="flex items-center gap-2 text-xs text-slate-300 font-mono truncate">
                    <FolderTree className="w-3.5 h-3.5 text-slate-500 shrink-0" />
                    <span className="truncate">godot_client/{selectedFile.path}</span>
                  </div>
                  <div className="flex items-center gap-3 text-xs text-slate-400 tabular-nums shrink-0">
                    <span>{selectedFile.group}</span>
                    <span aria-hidden="true">·</span>
                    <span>{selectedFile.lineCount} lines</span>
                  </div>
                </div>

                <div className="flex-1 overflow-auto p-6">
                  <pre className="text-[13px] leading-6 font-mono text-slate-200">
                    {selectedFile.content.split('\n').map((line, idx) => (
                      <div key={idx} className="flex hover:bg-slate-800/35 px-2 -mx-2 rounded">
                        <span className="w-10 pr-4 text-right text-slate-600 select-none shrink-0 tabular-nums">
                          {idx + 1}
                        </span>
                        <span className="whitespace-pre-wrap break-words">{line || ' '}</span>
                      </div>
                    ))}
                  </pre>
                </div>
              </>
            ) : (
              <div className="flex-1 flex items-center justify-center p-8 text-sm text-slate-400">
                Select a Godot project file from the left tree to inspect its source.
              </div>
            )}
          </main>
        </div>
      ) : (
        <main className="flex-1 overflow-y-auto p-6 lg:p-10">
          <div className="max-w-5xl mx-auto space-y-10">
            {/* Summary Strip */}
            <section className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div className="p-5 bg-[#0F172A] border border-slate-800 rounded-lg">
                <div className="text-xs text-slate-400">Target Engine &amp; Renderer</div>
                <div className="mt-1.5 text-lg font-semibold text-slate-100">Godot 4.3 · Mobile</div>
                <div className="mt-1 text-xs text-slate-400">ETC2/ASTC textures · Landscape</div>
              </div>
              <div className="p-5 bg-[#0F172A] border border-slate-800 rounded-lg">
                <div className="text-xs text-slate-400">Client Implementation</div>
                <div className="mt-1.5 text-lg font-semibold text-slate-100 tabular-nums">
                  {scriptCount} GDScript · {sceneCount} Scenes
                </div>
                <div className="mt-1 text-xs text-slate-400 tabular-nums">{totalLines} total lines in godot_client/</div>
              </div>
              <div className="p-5 bg-[#0F172A] border border-slate-800 rounded-lg">
                <div className="text-xs text-slate-400">Android Export Target</div>
                <div className="mt-1.5 text-lg font-semibold text-slate-100">arm64-v8a · API 24–34</div>
                <div className="mt-1 text-xs text-slate-400">Immersive APK preset configured</div>
              </div>
            </section>

            {/* Decoupled Module Table */}
            <section className="space-y-4">
              <div>
                <h2 className="text-lg font-semibold text-slate-100">Modular Client Architecture</h2>
                <p className="mt-1 text-sm text-slate-400">
                  Subsystems communicate through signals and autoload contracts rather than direct node coupling.
                </p>
              </div>
              <div className="border border-slate-800 rounded-lg overflow-hidden bg-[#0F172A]">
                <table className="w-full text-left border-collapse">
                  <thead>
                    <tr className="border-b border-slate-800 text-xs text-slate-400">
                      <th className="py-3 px-4 font-medium">Module</th>
                      <th className="py-3 px-4 font-medium">Primary Script</th>
                      <th className="py-3 px-4 font-medium">Responsibility</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-800/80 text-sm">
                    {ARCHITECTURE_MODULES.map((item) => (
                      <tr key={item.module} className="hover:bg-slate-800/30 transition-colors">
                        <td className="py-3 px-4 font-medium text-slate-100 whitespace-nowrap align-top">
                          {item.module}
                        </td>
                        <td className="py-3 px-4 align-top">
                          <button
                            type="button"
                            onClick={() => {
                              setSelectedPath(item.path);
                              setActiveView('files');
                            }}
                            className="text-xs font-mono text-sky-400 hover:underline text-left"
                          >
                            {item.path}
                          </button>
                        </td>
                        <td className="py-3 px-4 text-slate-300 text-xs leading-relaxed">
                          {item.responsibility}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>

            {/* Setup & Limitations */}
            <section className="grid grid-cols-1 md:grid-cols-2 gap-6">
              <div className="p-6 bg-[#0F172A] border border-slate-800 rounded-lg space-y-3">
                <div className="flex items-center gap-2 text-sm font-semibold text-slate-100">
                  <Smartphone className="w-4 h-4 text-sky-400" />
                  <span>Running &amp; Android Export</span>
                </div>
                <ol className="text-xs text-slate-300 space-y-2 list-decimal list-inside leading-relaxed">
                  <li>Open Godot 4.3+ and import <code className="text-slate-200">godot_client/project.godot</code>.</li>
                  <li>Press F5 to test in editor with WASD/Mouse or desktop touch controls.</li>
                  <li>Install Android Export Templates, Android SDK (API 34), and OpenJDK 17.</li>
                  <li>Export using the preconfigured <code className="text-slate-200">Android</code> preset in <code className="text-slate-200">export_presets.cfg</code>.</li>
                </ol>
              </div>

              <div className="p-6 bg-[#0F172A] border border-slate-800 rounded-lg space-y-3">
                <div className="flex items-center gap-2 text-sm font-semibold text-slate-100">
                  <Terminal className="w-4 h-4 text-amber-400" />
                  <span>Workspace Notes &amp; Limitations</span>
                </div>
                <ul className="text-xs text-slate-300 space-y-2 list-disc list-inside leading-relaxed">
                  <li>Godot Engine binary and a GitHub remote are not present inside this web sandbox; scenes/scripts were authored directly and require Godot 4.3+ locally for runtime verification and APK export.</li>
                  <li>Environment geometry uses primitive CSG blocks and procedural WAV audio as functional test-house placeholders.</li>
                  <li>Single-player only in Task 001; server-authoritative multiplayer hooks are reserved in <code className="text-slate-200">GameStateManager</code> and <code className="text-slate-200">PlayerController</code>.</li>
                </ul>
              </div>
            </section>
          </div>
        </main>
      )}
    </div>
  );
}
