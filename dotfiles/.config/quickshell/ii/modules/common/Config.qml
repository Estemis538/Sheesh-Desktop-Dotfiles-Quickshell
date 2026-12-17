pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common.functions

Singleton {
    id: root
    property string filePath: Directories.shellConfigPath
    property alias options: configOptionsJsonAdapter
    property bool ready: false
    property int readWriteDelay: 50 // milliseconds
    property bool blockWrites: false

    function setNestedValue(nestedKey, value) {
        let keys = nestedKey.split(".");
        let obj = root.options;
        let parents = [obj];

        // Traverse and collect parent objects
        for (let i = 0; i < keys.length - 1; ++i) {
            if (!obj[keys[i]] || typeof obj[keys[i]] !== "object") {
                obj[keys[i]] = {};
            }
            obj = obj[keys[i]];
            parents.push(obj);
        }

        // Convert value to correct type using JSON.parse when safe
        let convertedValue = value;
        if (typeof value === "string") {
            let trimmed = value.trim();
            if (trimmed === "true" || trimmed === "false" || !isNaN(Number(trimmed))) {
                try {
                    convertedValue = JSON.parse(trimmed);
                } catch (e) {
                    convertedValue = value;
                }
            }
        }

        obj[keys[keys.length - 1]] = convertedValue;
    }

    Timer {
        id: fileReloadTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            configFileView.reload()
        }
    }

    Timer {
        id: fileWriteTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            configFileView.writeAdapter()
        }
    }

    FileView {
        id: configFileView
        path: root.filePath
        watchChanges: true
        blockWrites: root.blockWrites
        onFileChanged: fileReloadTimer.restart()
        onAdapterUpdated: fileWriteTimer.restart()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        JsonAdapter {
            id: configOptionsJsonAdapter

            property string panelFamily: "ii" // "ii", "waffle"

            property JsonObject policies: JsonObject {
                property int ai: 1 // 0: No | 1: Yes | 2: Local
                property int weeb: 1 // 0: No | 1: Open | 2: Closet
            }

            property JsonObject ai: JsonObject {
                property string systemPrompt: "## Style\n- Use casual tone, don't be formal!\n- Always be brief and to the point, unless asked otherwise\n- Don't repeat the user's question\n- Be approachable: Avoid using overly complicated, domain-specific terms and provide analogies when asked to explain a concept\n\n## Context (ignore when irrelevant)\n- You are a helpful and inspiring sidebar assistant on a {DISTRO} Linux system\n- Desktop environment: {DE}\n- Current date & time: {DATETIME}\n- Focused app: {WINDOWCLASS}\n\n## Presentation\n- Use Markdown features in your response: \n  - **Bold** text to **highlight keywords** in your response\n  - **Split long information into small sections** with h2 headers and a relevant emoji at the start of it (for example `## 🐧 Linux`). Bullet points are preferred over long paragraphs, unless you're offering writing support or instructed otherwise by the user.\n- Asked to compare different options? You should firstly use a table to compare the main aspects, then elaborate or include relevant comments from online forums *after* the table. Make sure to provide a final recommendation for the user's use case!\n- Use LaTeX formatting for mathematical and scientific notations whenever appropriate. Enclose all LaTeX '$$' delimiters. NEVER generate LaTeX code in a latex block unless the user explicitly asks for it. DO NOT use LaTeX for regular documents (resumes, letters, essays, CVs, etc.).\n\nThanks!\n"
                property string tool: "functions" // search, functions, or none
                property list<var> extraModels: [
                    {
                        "api_format": "openai", // Most of the time you want "openai". Use "gemini" for Google's models
                        "description": "This is a custom model. Edit the config to add more! | Anyway, this is DeepSeek R1 Distill LLaMA 70B",
                        "endpoint": "https://openrouter.ai/api/v1/chat/completions",
                        "homepage": "https://openrouter.ai/deepseek/deepseek-r1-distill-llama-70b:free", // Not mandatory
                        "icon": "spark-symbolic", // Not mandatory
                        "key_get_link": "https://openrouter.ai/settings/keys", // Not mandatory
                        "key_id": "openrouter",
                        "model": "deepseek/deepseek-r1-distill-llama-70b:free",
                        "name": "Custom: DS R1 Dstl. LLaMA 70B",
                        "requires_key": true
                    }
                ]
            }

            property JsonObject appearance: JsonObject {
                property bool extraBackgroundTint: true
                property int fakeScreenRounding: 2 // 0: None | 1: Always | 2: When not fullscreen
                property JsonObject fonts: JsonObject {
                    property string main: "Google Sans Flex"
                    property string numbers: "Google Sans Flex"
                    property string title: "Google Sans Flex"
                    property string iconNerd: "JetBrains Mono NF"
                    property string monospace: "JetBrains Mono NF"
                    property string reading: "Readex Pro"
                    property string expressive: "Space Grotesk"
                }
                property JsonObject transparency: JsonObject {
                    property bool enable: false
                    property bool automatic: true
                    property real backgroundTransparency: 0.11
                    property real contentTransparency: 0.57
                }
                property JsonObject wallpaperTheming: JsonObject {
                    property bool enableAppsAndShell: true
                    property bool enableQtApps: true
                    property bool enableTerminal: true
                    property JsonObject terminalGenerationProps: JsonObject {
                        property real harmony: 0.6
                        property real harmonizeThreshold: 100
                        property real termFgBoost: 0.35
                        property bool forceDarkMode: false
                    }
                }
                property JsonObject palette: JsonObject {
                    property string type: "auto" // Allowed: auto, scheme-content, scheme-expressive, scheme-fidelity, scheme-fruit-salad, scheme-monochrome, scheme-neutral, scheme-rainbow, scheme-tonal-spot
                    property string accentColor: ""
                }
            }

            property JsonObject interfaceSettings: JsonObject {
                property bool glassPanels: false
                property real sidebarLeftGlassOpacity: 0.78 // Win+B panel background in glass mode (was 0.15 → unreadable on bright wallpapers)
            }

            property JsonObject audio: JsonObject {
                // Values in %
                property JsonObject protection: JsonObject {
                    // Prevent sudden bangs
                    property bool enable: false
                    property real maxAllowedIncrease: 10
                    property real maxAllowed: 99
                }
            }

            property JsonObject apps: JsonObject {
                property string bluetooth: "kcmshell6 kcm_bluetooth"
                property string changePassword: "kitty -1 --hold=yes fish -i -c 'passwd'"
                property string network: "kcmshell6 kcm_networkmanagement"
                property string manageUser: "kcmshell6 kcm_users"
                property string networkEthernet: "kcmshell6 kcm_networkmanagement"
                property string taskManager: "plasma-systemmonitor --page-name Processes"
                property string terminal: "kitty -1" // This is only for shell actions
                property string update: "kitty -1 --hold=yes fish -i -c 'pkexec pacman -Syu'"
                property string volumeMixer: `~/.config/hypr/hyprland/scripts/launch_first_available.sh "pavucontrol-qt" "pavucontrol"`
            }

            property JsonObject background: JsonObject {
                // Cells reserved by desktop widgets ("hitboxes"), drawn on the icon grid
                property JsonObject desktopGrid: JsonObject {
                    property string hitboxColor: "#ff5a5a"
                    property real hitboxSaturation: 1.0   // multiplier of the color's saturation (0 = gray)
                    property real hitboxBrightness: 1.0   // multiplier of the color's lightness
                    property real hitboxFillOpacity: 0.10
                    property real hitboxBorderOpacity: 0.35
                    property int hitboxBorderWidth: 1
                    property bool hitboxAlwaysShow: false // false = only while dragging icons
                    // Rubber-band selection rectangle (drag on empty desktop)
                    property string selectionColor: "#80b3ff"
                    property real selectionSaturation: 1.0
                    property real selectionBrightness: 1.0
                    property real selectionFillOpacity: 0.18
                    property real selectionBorderOpacity: 0.75
                    property int selectionBorderWidth: 1
                }
                // Desktop right-click menus: background opacity (0 = fully transparent, 1 = solid)
                property JsonObject contextMenus: JsonObject {
                    property real desktopOpacity: 1.0
                    property real shortcutOpacity: 1.0
                }
                // iPhone-like depth effect: the clock sits between the full photo and its cut-out subject
                property JsonObject depthEffect: JsonObject {
                    property bool enable: false
                    property string backgroundPath: "" // full photo (applied as the wallpaper)
                    property string foregroundPath: "" // main subject on a transparent background (PNG), same aspect as the full photo
                    property bool editMode: false      // shows a drag handle over the clock on the desktop
                    property real x: 0.5               // clock centre, fraction of the screen
                    property real y: 0.24
                    property int size: 180             // time font size, px
                    property string layout: "classic"  // classic | stacked | minimal | dateBelow | editorial
                    property string style: "glossy"    // solid | glossy | glass | liquid | outline | gradient | neon
                    property string font: "inter"      // see DepthClockFace.fontPresets (system + bundled fonts in assets/fonts/depth)
                    property int weight: 600
                    property real letterSpacing: 0
                    property real dateScale: 0.15      // date size relative to the time
                    property int dateGap: 0            // extra space between date and time, px (can be negative)
                    property int lineGap: 0            // extra space between hours and minutes in the stacked layout, px
                    property bool showDate: true
                    property bool use24h: true
                    property bool leadingZero: true
                    property string colorMode: "white" // white | theme | black | custom
                    property string customColor: "#ffffff"
                    property string gradientPreset: "sunset" // sunset | ocean | aurora | candy | fire | mono
                    property real opacity: 0.95
                    property bool shadow: true
                    property bool rim: true            // light outline around the digits (glossy / glass styles)
                    property bool showWhenLocked: true
                    // Saved setups: { id, name, backgroundPath, foregroundPath, settings: { ...clock options } }
                    property list<var> presets: []
                    property string activePreset: "" // id of the preset being edited (changes are saved into it)
                }
                property bool hideDesktop: false // "Скрыть всё": hides all desktop widgets + shortcuts (wallpaper stays)
                property JsonObject widgets: JsonObject {
                    property JsonObject clock: JsonObject {
                        property bool enable: true
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property bool showOnlyWhenLocked: false
                        property string placementStrategy: "leastBusy" // "free", "leastBusy", "mostBusy"
                        property real x: 100
                        property real y: 100
                        property bool draggable: true
                        property string style: "cookie"        // Options: "cookie", "digital"
                        property string styleLocked: "cookie"  // Options: "cookie", "digital"
                        property JsonObject cookie: JsonObject {
                            property bool aiStyling: false
                            property int sides: 14
                            property string dialNumberStyle: "full"   // Options: "dots" , "numbers", "full" , "none"
                            property string hourHandStyle: "fill"     // Options: "classic", "fill", "hollow", "hide"
                            property string minuteHandStyle: "medium" // Options "classic", "thin", "medium", "bold", "hide"
                            property string secondHandStyle: "dot"    // Options: "dot", "line", "classic", "hide"
                            property string dateStyle: "bubble"       // Options: "border", "rect", "bubble" , "hide"
                            property bool timeIndicators: true
                            property bool hourMarks: false
                            property bool dateInClock: true
                            property bool constantlyRotate: false
                            property bool useSineCookie: false
                        }
                        property JsonObject digital: JsonObject {
                            property bool adaptiveAlignment: true
                            property bool showDate: true
                            property bool animateChange: true
                            property bool vertical: false
                            property JsonObject font: JsonObject {
                                property string family: "Google Sans Flex"
                                property real weight: 350
                                property real width: 100
                                property real size: 90
                                property real roundness: 0
                            }
                            property string customColor: ""
                        }
                        property JsonObject quote: JsonObject {
                            property bool enable: false
                            property string text: ""
                        }
                    }
                    property JsonObject musicWaves: JsonObject {
                        property bool enable: true
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real x: 100
                        property real y: 650
                        property int widgetWidth: 560
                        property int widgetHeight: 190
                        property bool pinned: true // stay in place when switching workspaces (no parallax)
                        property bool showTitle: true
                        property int titleSize: 16
                        property string preset: "theme" // theme | sunset | ocean | neon | aurora | fire | candy | mono | black | custom
                        property string color1: "#ff7a59"
                        property string color2: "#ff4f8b"
                        property string color3: "#9b5cff"
                        property int edgeFade: 20 // % of width at each side that fades out softly
                        property bool onlyMusic: true // ignore videos (YouTube, mpv, ...) — react only to music
                        property string musicSites: "music.youtube.com, open.spotify.com, soundcloud.com, music.yandex, vk.com/audio, vk.com/music, deezer.com, music.apple.com, tidal.com, bandcamp.com"
                    }
                    property JsonObject weather: JsonObject {
                        property bool enable: false
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free" // "free", "leastBusy", "mostBusy"
                        property real x: 400
                        property real y: 100
                        property bool draggable: true
                        property string customColor: ""
                    }
                    property JsonObject obsidianNotes: JsonObject {
                        property bool enable: true
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real x: 100
                        property real y: 250
                        property real widgetWidth: 340
                        property real widgetHeight: 420
                        property real opacity: 0.85
                        property int borderRadius: 16
                        property string vaultPath: ""
                        property string defaultNote: ""
                    }
                    property JsonObject screenTime: JsonObject {
                        property bool enable: true
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real x: 1514
                        property real y: 485
                        property real widgetWidth: 340
                        property real widgetHeight: 440
                        property real opacity: 0.85
                        property int borderRadius: 16
                        property int topCount: 6
                    }
                    property JsonObject music: JsonObject {
                        property bool enable: false
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real opacity: 0.4
                        property int blurRadius: 20
                        property string customColor: ""
                        property string buttonColor: ""
                        property bool waveMode: false
                        property bool liveMusic: false
                        property int albumArtRadius: 12
                        property real widgetWidth: 320
                        property real widgetHeight: 180
                        property int borderRadius: 16
                        property bool showBackground: true
                        property real x: 100
                        property real y: 100
                    }
                    // macOS-style square clock: big digits inside a ring of minute ticks
                    property JsonObject squareClock: JsonObject {
                        property bool enable: false
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real x: 120
                        property real y: 120
                        property int size: 170
                        property string theme: "light"   // light | dark | glass | accent
                        property bool use24h: true
                        property bool secondsTicks: true  // ticks fill up with the passing seconds
                        property bool showDate: false
                        property int borderRadius: 38
                    }
                    // Apple-style weather card, small square or wide with an hourly forecast
                    property JsonObject weatherCard: JsonObject {
                        property bool enable: false
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property bool draggable: true
                        property real x: 320
                        property real y: 120
                        property string size: "wide"      // small | wide
                        property string theme: "auto"     // auto (sky by weather) | glass | dark
                        property string cityLabel: ""     // override the city name shown
                        property int hours: 6
                        property int borderRadius: 26
                        property real opacity: 1
                    }
                    // Photo frames, any number of them: { id, path, x, y, size, radius, enable, fit }
                    property list<var> photos: []
                    // macOS-like widgets, any number of each: { id, type, size, x, y, enable, opts: {} }
                    property list<var> instances: []
                    property JsonObject desktopHub: JsonObject {
                        property bool enable: false
                        property bool allWorkspaces: true
                        property string workspaces: "1,2,3,4,5,6,7,8,9,10"
                        property string placementStrategy: "free"
                        property real x: 480
                        property real y: 100
                        property bool draggable: true
                        property real widgetWidthPercent: 30 // % of screen width, so it stays proportional on any monitor
                        property real widgetHeight: 548
                        property real opacity: 0.85
                        property int borderRadius: 20
                        property JsonObject sections: JsonObject {
                            property bool quickApps: true
                            property bool presets: true
                            property bool notes: true
                            property bool tasks: true
                            property bool music: true
                            property bool notifications: true
                        }
                        property JsonObject music: JsonObject {
                            property bool showAlbumCover: true
                            property string preferredPlayer: "" // MprisPlayer identity, "" = automatic
                            property bool hideWhenIdle: false
                        }
                        property JsonObject notifications: JsonObject {
                            property int count: 3
                        }
                        property JsonObject tasks: JsonObject {
                            property int count: 5
                        }
                    }
                }
                // Widget gallery (edit mode): favourites and tile order, by gallery item id
                property JsonObject widgetGallery: JsonObject {
                    property list<string> favorites: []
                    property list<string> order: []
                    property string lastCategory: "all"
                }
                property string wallpaperPath: ""
                property string thumbnailPath: ""
                property bool hideWhenFullscreen: true
                property JsonObject parallax: JsonObject {
                    property bool vertical: false
                    property bool autoVertical: false
                    property bool enableWorkspace: false
                    property real workspaceZoom: 1.07 // Relative to wallpaper size
                    property bool enableSidebar: false
                    property real widgetsFactor: 0 // 0 = widgets stay put, only the wallpaper moves
                }
            }

            property JsonObject bar: JsonObject {
                property JsonObject autoHide: JsonObject {
                    property bool enable: false
                    property int hoverRegionWidth: 2
                    property bool pushWindows: false
                    property JsonObject showWhenPressingSuper: JsonObject {
                        property bool enable: true
                        property int delay: 140
                    }
                }
                property bool bottom: false // Instead of top
                property int cornerStyle: 0 // 0: Hug | 1: Float | 2: Plain rectangle
                property bool floatStyleShadow: true // Show shadow behind bar when cornerStyle == 1 (Float)
                property bool borderless: false // true for no grouping of items
                property string topLeftIcon: "spark" // Options: "distro" or any icon name in ~/.config/quickshell/ii/assets/icons
                property bool showBackground: true
                property bool verbose: true
                property bool vertical: false
                property JsonObject resources: JsonObject {
                    property bool alwaysShowSwap: true
                    property bool alwaysShowCpu: true
                    property int memoryWarningThreshold: 95
                    property int swapWarningThreshold: 85
                    property int cpuWarningThreshold: 90
                }
                property list<string> screenList: [] // List of names, like "eDP-1", find out with 'hyprctl monitors' command
                property JsonObject utilButtons: JsonObject {
                    property bool showScreenSnip: true
                    property bool showColorPicker: false
                    property bool showMicToggle: false
                    property bool showKeyboardToggle: true
                    property bool showDarkModeToggle: true
                    property bool showPerformanceProfileToggle: false
                    property bool showScreenRecord: false
                }
                property JsonObject workspaces: JsonObject {
                    property bool monochromeIcons: true
                    property int shown: 10
                    property bool showAppIcons: true
                    property bool alwaysShowNumbers: false
                    property int showNumberDelay: 300 // milliseconds
                    property list<string> numberMap: ["1", "2"] // Characters to show instead of numbers on workspace indicator
                    property bool useNerdFont: false
                }
                property JsonObject weather: JsonObject {
                    property bool enable: false
                    property bool enableGPS: true // gps based location
                    property string city: "" // When 'enableGPS' is false
                    property bool useUSCS: false // Instead of metric (SI) units
                    property int fetchInterval: 10 // minutes
                }
                property JsonObject indicators: JsonObject {
                    property JsonObject notifications: JsonObject {
                        property bool showUnreadCount: false
                    }
                }
                property JsonObject tooltips: JsonObject {
                    property bool clickToShow: false
                }
            }

            property JsonObject battery: JsonObject {
                property int low: 20
                property int critical: 5
                property int full: 101
                property bool automaticSuspend: true
                property int suspend: 3
            }

            property JsonObject calendar: JsonObject {
                property string locale: "en-GB"
            }

            property JsonObject cheatsheet: JsonObject {
                // Use a nerdfont to see the icons
                // 0: 󰖳  | 1: 󰌽 | 2: 󰘳 | 3:  | 4: 󰨡
                // 5:  | 6:  | 7: 󰣇 | 8:  | 9: 
                // 10:  | 11:  | 12:  | 13:  | 14: 󱄛
                property string superKey: ""
                property bool useMacSymbol: false
                property bool splitButtons: false
                property bool useMouseSymbol: false
                property bool useFnSymbol: false
                property JsonObject fontSize: JsonObject {
                    property int key: Appearance.font.pixelSize.smaller
                    property int comment: Appearance.font.pixelSize.smaller
                }
            }

            property JsonObject conflictKiller: JsonObject {
                property bool autoKillNotificationDaemons: false
                property bool autoKillTrays: false
            }

            property JsonObject crosshair: JsonObject {
                // Valorant crosshair format. Use https://www.vcrdb.net/builder
                property string code: "0;P;d;1;0l;10;0o;2;1b;0"
            }

            property JsonObject dock: JsonObject {
                property bool enable: false
                property bool monochromeIcons: true
                property real height: 60
                property real hoverRegionHeight: 2
                property bool pinnedOnStartup: false
                property bool hoverToReveal: true // When false, only reveals on empty workspace
                property int position: 0 // 0: Bottom | 1: Top | 2: Left | 3: Right
                property list<string> pinnedApps: [ // IDs of pinned entries
                    "org.kde.dolphin", "kitty",]
                property list<string> ignoredAppRegexes: []
            }

            // Unified taskbar (bar + dock merged, Windows-like). Replaces Bar and Dock when enabled.
            property JsonObject taskbar: JsonObject {
                property bool enable: false
                property int height: 48
                property int widthPercent: 100 // Panel width, % of the screen width
                property int rounding: 0 // Corner radius. 0 = square corners (Windows style)
                property int margin: 0 // Gap between panel and screen edge. 0 = attached to the edge
                property int windowGap: 0 // Extra space between windows and the panel (px, can be negative)
                property bool centerApps: true // false: apps follow the left section
                property int mediaWidth: 220
                property JsonObject look: JsonObject {
                    property string preset: "glass" // Name of the applied template, "custom" after manual edits
                    property int colorSource: 0 // 0: Theme background | 1: Theme accent | 2: Custom color
                    property string customColor: "#1b1b1f"
                    property real panelOpacity: 0.15 // 0 = fully transparent, 1 = solid
                    property real groupOpacity: 1 // Opacity of the pills behind music / resources (multiplier)
                    property bool border: false
                }
                property list<var> userPresets: [] // Templates saved from the settings page
                property JsonObject workspacePopup: JsonObject {
                    property bool enable: true
                    property int duration: 1500 // ms the workspace indicator stays after switching
                }
            }

            property JsonObject interactions: JsonObject {
                property JsonObject scrolling: JsonObject {
                    property bool fasterTouchpadScroll: false // Enable faster scrolling with touchpad
                    property int mouseScrollDeltaThreshold: 120 // delta >= this then it gets detected as mouse scroll rather than touchpad
                    property int mouseScrollFactor: 120
                    property int touchpadScrollFactor: 450
                }
                property JsonObject deadPixelWorkaround: JsonObject { // Hyprland leaves out 1 pixel on the right for interactions
                    property bool enable: false
                }
            }

            property JsonObject language: JsonObject {
                property string ui: "auto" // UI language. "auto" for system locale, or specific language code like "zh_CN", "en_US"
                property JsonObject translator: JsonObject {
                    property string engine: "auto" // Run `trans -list-engines` for available engines. auto should use google
                    property string targetLanguage: "auto" // Run `trans -list-all` for available languages
                    property string sourceLanguage: "auto"
                }
            }

            property JsonObject launcher: JsonObject {
                property list<string> pinnedApps: [ "org.kde.dolphin", "kitty", "cmake-gui"]
            }

            property JsonObject light: JsonObject {
                property JsonObject night: JsonObject {
                    property bool automatic: true
                    property string from: "19:00" // Format: "HH:mm", 24-hour time
                    property string to: "06:30"   // Format: "HH:mm", 24-hour time
                    property int colorTemperature: 5000
                }
                property JsonObject antiFlashbang: JsonObject {
                    property bool enable: false
                }
            }

            property JsonObject lock: JsonObject {
                property bool useHyprlock: false
                property bool launchOnStartup: false
                property JsonObject blur: JsonObject {
                    property bool enable: true
                    property real radius: 100
                    property real extraZoom: 1.1
                }
                property bool centerClock: true
                property bool showLockedText: true
                property JsonObject security: JsonObject {
                    property bool unlockKeyring: true
                    property bool requirePasswordToPower: false
                }
                property bool materialShapeChars: true
            }

            property JsonObject media: JsonObject {
                // Attempt to remove dupes (the aggregator playerctl one and browsers' native ones when there's plasma browser integration)
                property bool filterDuplicatePlayers: true
            }

            property JsonObject networking: JsonObject {
                property string userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36"
            }

            property JsonObject notifications: JsonObject {
                property int timeout: 7000
                property JsonObject monitor: JsonObject {
                    property bool enable: false
                    property string name: "" // Name of the monitor to show notifications on, like "eDP-1". Find out with 'hyprctl monitors' command
                }
            }

            property JsonObject osd: JsonObject {
                property int timeout: 1000
            }

            property JsonObject osk: JsonObject {
                property string layout: "qwerty_full"
                property bool pinnedOnStartup: false
            }

            property JsonObject overlay: JsonObject {
                property bool openingZoomAnimation: true
                property bool darkenScreen: true
                property real clickthroughOpacity: 0.8
                property JsonObject floatingImage: JsonObject {
                    property string imageSource: "https://media.tenor.com/H5U5bJzj3oAAAAAi/kukuru.gif"
                    property real scale: 0.5
                }
            }

            property JsonObject overview: JsonObject {
                property bool enable: true
                property real scale: 0.18 // Relative to screen size
                property real rows: 2
                property real columns: 5
                property bool orderRightLeft: false
                property bool orderBottomUp: false
                property bool centerIcons: true
            }

            property JsonObject regionSelector: JsonObject {
                property JsonObject targetRegions: JsonObject {
                    property bool windows: true
                    property bool layers: false
                    property bool content: true
                    property bool showLabel: false
                    property real opacity: 0.3
                    property real contentRegionOpacity: 0.8
                    property int selectionPadding: 5
                }
                property JsonObject rect: JsonObject {
                    property bool showAimLines: true
                }
                property JsonObject circle: JsonObject {
                    property int strokeWidth: 6
                    property int padding: 10
                }
                property JsonObject annotation: JsonObject {
                    property bool useSatty: false
                }
            }

            property JsonObject resources: JsonObject {
                property int updateInterval: 3000
                property int historyLength: 60
            }

            property JsonObject tray: JsonObject {
                property bool monochromeIcons: true
                property bool showItemId: false
                property bool invertPinnedItems: true // Makes the below a whitelist for the tray and blacklist for the pinned area
                property list<var> pinnedItems: [ "Fcitx" ]
                property bool filterPassive: true
            }

            property JsonObject musicRecognition: JsonObject {
                property int timeout: 16
                property int interval: 4
            }

            property JsonObject search: JsonObject {
                property int nonAppResultDelay: 30 // This prevents lagging when typing
                property string engineBaseUrl: "https://www.google.com/search?q="
                property list<string> excludedSites: ["quora.com", "facebook.com"]
                property bool sloppy: false // Uses levenshtein distance based scoring instead of fuzzy sort. Very weird.
                property JsonObject prefix: JsonObject {
                    property bool showDefaultActionsWithoutPrefix: true
                    property string action: "/"
                    property string app: ">"
                    property string clipboard: ";"
                    property string emojis: ":"
                    property string math: "="
                    property string shellCommand: "$"
                    property string webSearch: "?"
                }
                property JsonObject imageSearch: JsonObject {
                    property string imageSearchEngineBaseUrl: "https://lens.google.com/uploadbyurl?url="
                    property bool useCircleSelection: false
                }
            }

            property JsonObject sidebar: JsonObject {
                property bool keepRightSidebarLoaded: true
                property JsonObject translator: JsonObject {
                    property bool enable: false
                    property int delay: 300 // Delay before sending request. Reduces (potential) rate limits and lag.
                }
                property JsonObject ai: JsonObject {
                    property bool textFadeIn: false
                }
                property JsonObject booru: JsonObject {
                    property bool allowNsfw: false
                    property string defaultProvider: "yandere"
                    property int limit: 20
                    property JsonObject zerochan: JsonObject {
                        property string username: "[unset]"
                    }
                }
                property JsonObject cornerOpen: JsonObject {
                    property bool enable: true
                    property bool bottom: false
                    property bool valueScroll: true
                    property bool clickless: false
                    property int cornerRegionWidth: 250
                    property int cornerRegionHeight: 5
                    property bool visualize: false
                    property bool clicklessCornerEnd: true
                    property int clicklessCornerVerticalOffset: 1
                }

                property JsonObject quickToggles: JsonObject {
                    property string style: "android" // Options: classic, android
                    property JsonObject android: JsonObject {
                        property int columns: 5
                        property list<var> toggles: [
                            { "size": 2, "type": "network" },
                            { "size": 2, "type": "bluetooth"  },
                            { "size": 1, "type": "idleInhibitor" },
                            { "size": 1, "type": "mic" },
                            { "size": 2, "type": "audio" },
                            { "size": 2, "type": "nightLight" }
                        ]
                    }
                }

                property JsonObject quickSliders: JsonObject {
                    property bool enable: false
                    property bool showMic: false
                    property bool showVolume: true
                    property bool showBrightness: true
                }
            }

            property JsonObject screenRecord: JsonObject {
                property string savePath: Directories.videos.replace("file://","") // strip "file://"
            }

            property JsonObject screenSnip: JsonObject {
                property string savePath: "" // only copy to clipboard when empty
            }

            property JsonObject sounds: JsonObject {
                property bool battery: false
                property bool pomodoro: false
                property string theme: "freedesktop"
            }

            property JsonObject time: JsonObject {
                // https://doc.qt.io/qt-6/qtime.html#toString
                property string format: "hh:mm"
                property string shortDateFormat: "dd/MM"
                property string dateWithYearFormat: "dd/MM/yyyy"
                property string dateFormat: "ddd, dd/MM"
                property JsonObject pomodoro: JsonObject {
                    property int breakTime: 300
                    property int cyclesBeforeLongBreak: 4
                    property int focus: 1500
                    property int longBreak: 900
                }
                property bool secondPrecision: false
            }

            property JsonObject updates: JsonObject {
                property bool enableCheck: true
                property int checkInterval: 120 // minutes
                property int adviseUpdateThreshold: 75 // packages
                property int stronglyAdviseUpdateThreshold: 200 // packages
            }
            
            property JsonObject wallpaperSelector: JsonObject {
                property bool useSystemFileDialog: false
            }
            
            property JsonObject windows: JsonObject {
                property bool showTitlebar: true // Client-side decoration for shell apps
                property bool centerTitle: true
            }

            property JsonObject hacks: JsonObject {
                property int arbitraryRaceConditionDelay: 20 // milliseconds
            }

            property JsonObject workSafety: JsonObject {
                property JsonObject enable: JsonObject {
                    property bool wallpaper: false
                    property bool clipboard: false
                }
                property JsonObject triggerCondition: JsonObject {
                    property list<string> networkNameKeywords: ["airport", "cafe", "college", "company", "eduroam", "free", "guest", "public", "school", "university"]
                    property list<string> fileKeywords: ["anime", "booru", "ecchi", "hentai", "yande.re", "konachan", "breast", "nipples", "pussy", "nsfw", "spoiler", "girl"]
                    property list<string> linkKeywords: ["hentai", "porn", "sukebei", "hitomi.la", "rule34", "gelbooru", "fanbox", "dlsite"]
                }
            }

            property JsonObject waffles: JsonObject {
                // Some spots are kinda janky/awkward. Setting the following to
                // false will make (some) stuff also be like that for accuracy. 
                // Example: the right-click menu of the Start button
                property JsonObject tweaks: JsonObject {
                    property bool switchHandlePositionFix: true
                    property bool smootherMenuAnimations: true
                    property bool smootherSearchBar: true
                }
                property JsonObject bar: JsonObject {
                    property bool bottom: true
                    property bool leftAlignApps: false
                }
                property JsonObject actionCenter: JsonObject {
                    property list<string> toggles: [ "network", "bluetooth", "easyEffects", "powerProfile", "idleInhibitor", "nightLight", "darkMode", "antiFlashbang", "cloudflareWarp", "mic", "musicRecognition", "notifications", "onScreenKeyboard", "gameMode", "screenSnip", "colorPicker" ]
                }
                property JsonObject calendar: JsonObject {
                    property bool force2CharDayOfWeek: true
                }
            }
        }
    }
}
