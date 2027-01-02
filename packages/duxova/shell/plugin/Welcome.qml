import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modals.Greeter
import qs.Modules.Settings.Widgets
import qs.Services
import qs.Widgets
import "Words.js" as Words

Page {
    id: root

    readonly property var words: Words.forLocale(Qt.locale().name)
    property var info: ({})
    readonly property bool known: info.tpm !== undefined
    property var notices: []
    property var apps: []      // that came after the installation; see desktop/user-update
    property var added: []     // of those, here and now
    property var declined: []
    property bool appsOpen: false
    readonly property real textStart: Theme.iconSize + Theme.spacingL  // of a row with an icon
    // What the window manager in use has in its configuration; see desktop/skel.
    readonly property var shortcuts: [
        ["E", I18n.tr("Files")],
        ["T", words.key_terminal],
        ...(CompositorService.isLabwc ? [] : [["← →", words.key_focus], ["Shift+← →", words.key_move]]),
        ...(CompositorService.isNiri || CompositorService.isHyprland ? [["O / Tab", I18n.tr("Overview")]]
            : CompositorService.isMango ? [["O", I18n.tr("Overview")], ["Tab", words.key_focus]]
            : CompositorService.isUmbriel ? [["D", I18n.tr("Overview")]] : []),
        ["Q", words.key_close],
        [",", words.key_settings],
        ["V", words.key_clipboard],
        [".", words.key_emoji],
        ["Ctrl+N", I18n.tr("Notifications")],
        ["Alt+L", I18n.tr("Lock screen")]
    ]
    property var languages: []
    readonly property int snapshotsStep: 3
    property bool snapshotsOpened: false
    onStepChanged: snapshotsOpened = snapshotsOpened || step === snapshotsStep

    title: words.window_name
    tabs: [
        {text: words.tab_start, icon: "waving_hand", accent: "purple", hint: words.hint_start},
        {text: words.look_title, icon: "palette", accent: "pink", hint: words.hint_look},
        {text: words.tab_extras, icon: "extension", accent: "green", hint: words.hint_extras},
        {text: words.tab_backup, icon: "history", accent: "yellow", hint: words.hint_backup},
        {text: words.disk_title, icon: "encrypted", accent: "orange", hint: words.hint_disk, hidden: known && !info.encrypted},
        {text: words.tab_system, icon: "deployed_code", accent: "blue", hint: words.hint_system},
        {text: words.tab_more, icon: "more_horiz", accent: "teal", hint: words.hint_more}
    ]
    subTitle: sub === "unlock" ? words.tpm_title : words.pass_title
    property int jobs: 0
    readonly property var coming: info.coming ?? []

    Timer {
        interval: 15000
        repeat: true
        running: root.visible && root.coming.length > 0
        onTriggered: reader.running = true
    }
    busy: jobs > 0

    component App: Extra {
        required property var modelData
        page: root
        iconName: modelData.icon
        title: modelData.name
        subtitle: root.words["notice_" + modelData.id + "_text"] ?? ""
        once: false
        done: modelData.installed === true || root.added.includes(modelData.id)
        command: ["pkexec", "/usr/bin/duxova", "--yes", "app", modelData.id]
        openCommand: modelData.open ?? []
        onFinished: root.added = root.added.concat(modelData.id)
    }

    Process {
        id: reader
        running: true
        command: ["duxova", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (error) {
                    console.warn("duxova info:", error);
                }
            }
        }
    }

    Process {
        running: true
        command: ["/usr/libexec/duxova/user-update", "notices"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    const all = JSON.parse(text);
                    root.notices = all.list;
                    root.apps = all.apps;
                }
            }
        }
    }

    Column {
        visible: root.step === 0
        width: parent.width
        spacing: root.spacing

        DShapeHero {
            id: banner
            width: parent.width
            backdrop: Component {
                Backdrop {
                    hero: banner
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Wordmark {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 80
                    ink: banner.contentColor
                }

                StyledText {
                    visible: root.guided
                    width: parent.width
                    text: root.words.welcome_title
                    font.pixelSize: Theme.fontSizeXXLarge
                    font.weight: Theme.fontWeightBold
                    color: banner.contentColor
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                StyledText {
                    visible: root.guided
                    width: parent.width
                    text: root.words.welcome_text
                    font.pixelSize: Theme.fontSizeMedium
                    color: banner.contentColor
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // For a bug report. This window and the rest of Duxova have the same version.
                StyledText {
                    width: parent.width
                    text: root.info.version ? "Duxova " + root.info.version : " "
                    font.pixelSize: Theme.fontSizeSmall
                    color: banner.contentColor
                    opacity: 0.7
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // In the first tour. Later it is under More.
        Certificate {
            visible: root.guided && (root.info.certificate ?? "") !== ""
            width: parent.width
            words: root.words
            onOpened: Qt.openUrlExternally(root.info.certificate)
        }

        SettingsCard {
            visible: root.notices.some(n => !root.declined.includes(n.id))
            title: root.words.news_title

            Repeater {
                model: root.notices.filter(n => n.level !== "offer")

                SettingsRow {
                    id: notice
                    required property var modelData
                    readonly property string name: "notice_" + modelData.id
                    iconName: ({news: "new_releases", change: "published_with_changes", action: "error"})[modelData.level]
                    title: root.words[name + "_title"] ?? ""
                    subtitle: root.words[name + "_text"] ?? ""

                    DButton {
                        visible: notice.modelData.run !== undefined
                        variant: "tonal"
                        text: root.words[notice.name + "_button"] ?? ""
                        onClicked: Quickshell.execDetached(notice.modelData.run)
                    }
                }
            }

            // Hidden and not taken out of the list, which would stop another one that is being installed.
            Repeater {
                model: root.notices.filter(n => n.level === "offer")

                App {
                    visible: !root.declined.includes(modelData.id)
                    title: root.words["notice_" + modelData.id + "_title"] ?? ""
                    skipText: root.words.offer_no
                    onSkipped: {
                        root.declined = root.declined.concat(modelData.id);
                        Quickshell.execDetached(["/usr/libexec/duxova/user-update", "decline", modelData.id]);
                    }
                }
            }
        }

        SettingsCard {
            title: root.words.keys_title

            SettingsRow {
                body: Column {
                    width: parent.width
                    spacing: Theme.spacingM

                    Row {
                        spacing: Theme.spacingXS
                        DKeycap {
                            visible: !CompositorService.isMiracle  // it has no key by itself
                            text: "Super"
                        }
                        StyledText {
                            visible: !CompositorService.isMiracle
                            anchors.verticalCenter: parent.verticalCenter
                            text: " / "
                            color: Theme.surfaceVariantText
                        }
                        DKeycap {
                            text: "Super"
                        }
                        DKeycap {
                            text: "␣"
                        }
                        StyledText {
                            leftPadding: Theme.spacingS
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.words.key_launcher
                            font.pixelSize: Theme.fontSizeMedium
                            color: Theme.surfaceText
                        }
                    }

                    Grid {
                        id: keys
                        width: parent.width
                        columns: 2
                        columnSpacing: Theme.spacingL
                        rowSpacing: Theme.spacingM

                        Repeater {
                            model: root.shortcuts

                            Row {
                                id: key
                                required property var modelData
                                width: (keys.width - keys.columnSpacing) / 2
                                spacing: Theme.spacingXS

                                Row {
                                    id: caps
                                    spacing: Theme.spacingXS
                                    Repeater {
                                        model: ["Super", ...key.modelData[0].split("+")]
                                        DKeycap {
                                            required property string modelData
                                            text: modelData
                                        }
                                    }
                                }
                                StyledText {
                                    width: key.width - caps.width - Theme.spacingXS
                                    leftPadding: Theme.spacingS
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: key.modelData[1]
                                    font.pixelSize: Theme.fontSizeMedium
                                    color: Theme.surfaceText
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }

                    Row {
                        visible: KeybindsService.cheatsheetProvider !== ""
                        spacing: Theme.spacingXS
                        DButton {
                            variant: "tonal"
                            iconName: "keyboard"
                            text: root.words.all_keys
                            onClicked: Quickshell.execDetached(["dms", "ipc", "call", "keybinds", "toggle", KeybindsService.cheatsheetProvider])
                        }
                        Item {
                            width: Theme.spacingS
                            height: 1
                        }
                        Repeater {
                            model: CompositorService.isNiri || CompositorService.isHyprland || CompositorService.isMango ? ["Super", "Shift", "/"] : []
                            DKeycap {
                                required property string modelData
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    Column {
        visible: root.step === 1
        width: parent.width
        spacing: root.spacing

        SettingsCard {
            title: root.words.look_wallpaper

            SettingsRow {
                body: MaterialWallpaperPresets {
                    readonly property var entry: SessionData.materialWallpaperEntry(SessionData.materialWallpaperTarget(""))
                    preset: SessionData.wallpaperPath === "" ? entry.preset : ""
                    seed: entry.seed
                    onSelected: preset => SessionData.setMaterialWallpaperPreset(SessionData.materialWallpaperTarget(""), preset)
                }
            }
        }

        SettingsCard {
            title: root.words.look_title

            SettingsToggleRow {
                iconName: "dark_mode"
                text: root.words.look_dark
                checked: !Theme.isLightMode
                onToggled: Theme.toggleLightMode()
            }

            SettingsToggleRow {
                iconName: "routine"
                text: root.words.look_auto
                description: root.words.look_auto_text
                checked: SessionData.themeModeAutoEnabled
                onToggled: checked => {
                    SettingsData.setMatugenSmartMode(false);
                    SessionData.setThemeModeAutoEnabled(checked);
                }
            }

            SettingsToggleRow {
                visible: NightModeService.gammaControlAvailable
                iconName: "nights_stay"
                text: root.words.look_night
                description: root.words.look_night_text
                checked: SessionData.nightModeAutoEnabled
                onToggled: checked => {
                    if (checked !== NightModeService.nightModeEnabled)
                        NightModeService.toggleNightMode();
                    SessionData.setNightModeAutoEnabled(checked);
                }
            }

            SettingsRow {
                iconName: "palette"
                title: root.words.look_more_title
                subtitle: root.words.look_more_text
                DButton {
                    variant: "tonal"
                    text: root.words.open
                    onClicked: PopoutService.openSettingsWithTab("theme")
                }
            }
        }

        SettingsCard {
            title: I18n.tr("Layout")

            SettingsRow {
                body: SettingsLayoutPicker {
                    width: parent.width
                }
            }

            SettingsRow {
                iconName: "density_medium"
                title: I18n.tr("Interface density", "interface density setting label")
                body: DButtonGroup {
                    readonly property var levels: ["spacious", "comfortable", "compact", "dense"]
                    width: parent.width
                    fillWidth: true
                    model: [I18n.tr("Spacious", "interface density option with the most room between items"), I18n.tr("Comfortable", "interface density option with the default spacing"), I18n.tr("Compact", "interface density option fitting the most items on screen"), I18n.tr("Dense", "interface density option denser than compact for small text and tight rows")]
                    currentIndex: Math.max(0, levels.indexOf(SettingsData.density))
                    onSelectionChanged: (index, selected) => {
                        if (selected)
                            SettingsData.set("density", levels[index]);
                    }
                }
            }
        }

        SettingsCard {
            SettingsRow {
                iconName: "settings"
                title: root.words.all_settings_title
                subtitle: root.words.all_settings_text
                DButton {
                    variant: "tonal"
                    text: root.words.open
                    onClicked: PopoutService.openSettings()
                }
            }
        }
    }

    Column {
        visible: root.step === 2
        width: parent.width
        spacing: root.spacing

        SettingsCard {
            title: root.words.setup_title
            visible: root.known

            Extra {
                page: root
                visible: root.info.nvidia === true
                iconName: "memory"
                title: root.words.nvidia_title
                subtitle: root.words.nvidia_text
                done: root.info.nvidia_done === true
                command: ["pkexec", "/usr/bin/duxova", "--yes", "nvidia"]
                doneText: root.words.restart_note
                onFinished: {
                    const code = output.match(/^code: (\d+)$/m);
                    if (code)
                        message = root.words.nvidia_code.arg(code[1]);
                }
            }

            Repeater {
                model: root.apps
                App {}
            }

            Extra {
                page: root
                iconName: "match_case"
                title: root.words.fonts_title
                subtitle: root.words.fonts_text
                done: root.info.fonts_done === true
                buttonText: root.words.accept
                command: ["pkexec", "/usr/bin/duxova", "--yes", "ms-fonts"]
                linkText: root.words.license
                link: "https://corefonts.sourceforge.net/eula.htm"
            }

            Extra {
                page: root
                visible: root.info.gaming === true
                iconName: "sports_esports"
                title: root.words.gaming_title
                subtitle: root.words.gaming_text
                done: root.info.gaming_done === true
                coming: !done && root.coming.includes("gaming")
                command: ["pkexec", "/usr/bin/duxova", "--yes", "gaming"]
                openCommand: ["sh", "-c", "exec setsid -f steam > /dev/null 2>&1"]
            }

            Extra {
                page: root
                iconName: "hub"
                title: "Tailscale"
                subtitle: root.words.tailscale_text
                once: false
                done: root.info.tailscale === true
                coming: !done && root.coming.includes("tailscale")
                buttonText: root.words.enable
                command: ["pkexec", "/usr/bin/duxova", "--yes", "tailscale", done ? "off" : "on"]
                openCommand: ["dms", "ipc", "call", "settings", "openWith", "network_tailscale"]
                doneText: done ? "" : root.words.tailscale_done
                undoText: root.words.tpm_off
                ready: !done || DMSService.capabilities.includes("tailscale")  // Dux Shell notices it some seconds later
                onFinished: reader.running = true
            }

            Extra {
                page: root
                iconName: "language"
                title: root.words.input_title
                subtitle: root.words.input_text
                done: (root.info.input ?? []).length > 0
                coming: !done && root.coming.some(e => e.startsWith("input-"))
                ready: root.languages.length > 0
                command: ["pkexec", "/usr/bin/duxova", "--yes", "input", ...root.languages]
                doneText: root.words.relogin_note

                body: Row {
                    spacing: Theme.spacingS
                    leftPadding: root.textStart
                    visible: (root.info.input ?? []).length === 0 && !root.coming.some(e => e.startsWith("input-"))
                    height: visible ? implicitHeight : 0
                    Repeater {
                        model: [["zh", "中文"], ["ja", "日本語"], ["ko", "한국어"]]
                        DButton {
                            required property var modelData
                            readonly property bool chosen: root.languages.includes(modelData[0])
                            variant: chosen ? "filled" : "outlined"
                            iconName: chosen ? "check" : ""
                            text: modelData[1]
                            onClicked: root.languages = chosen ? root.languages.filter(l => l !== modelData[0]) : [...root.languages, modelData[0]]
                        }
                    }
                }
            }
        }
    }

    // Made when it is first looked at: it measures the disk.
    Loader {
        visible: root.step === root.snapshotsStep
        active: root.snapshotsOpened
        width: parent.width
        sourceComponent: Snapshots {
            page: root
        }
    }

    Column {
        visible: root.step === 4 && root.sub === ""
        width: parent.width
        spacing: root.spacing

        SettingsCard {
            Extra {
                page: root
                id: tpm
                visible: root.info.tpm === true && !root.info.no_passphrase
                iconName: "lock_open"
                title: root.words.tpm_title
                subtitle: root.words[{pin: "tpm_is_pin", auto: "tpm_is_auto"}[root.info.tpm_mode] ?? "tpm_text"]
                once: false
                button: false
                doneText: root.words.restart_note
                clickable: true
                showChevron: true
                onClicked: root.sub = "unlock"
                onFinished: reader.running = true
            }

            Extra {
                page: root
                id: passphrase
                iconName: "password"
                title: root.words.pass_title
                subtitle: root.info.no_passphrase ? root.words.pass_open : root.words.pass_text
                once: false
                button: false
                command: ["pkexec", "/usr/bin/duxova", "passphrase"]
                doneText: root.words.pass_done
                onFinished: reader.running = true
                clickable: true
                showChevron: true
                onClicked: root.sub = "passphrase"
            }

            // What is missing for the security chip, and the way to it.
            SettingsRow {
                visible: root.info.tpm === false && !root.info.no_passphrase
                iconName: "memory"
                title: root.words.tpm_missing
                subtitle: root.words.tpm_missing_text

                FirmwareButton {}
            }

            SettingsRow {
                visible: root.info.efi === true && root.info.secure_boot === false && !root.info.no_passphrase
                iconName: "gpp_maybe"
                title: root.words.sb_off
                subtitle: root.words.sb_off_text + (root.info.tpm_mode ? " " + root.words.sb_again : "")

                FirmwareButton {
                    visible: possible && (root.info.nvidia_done !== true || prepare.done)
                }
            }

            // A driver from before Secure Boot has no key that the firmware knows, and would not load any more.
            Extra {
                page: root
                id: prepare
                visible: root.info.efi === true && root.info.secure_boot === false && root.info.nvidia_done === true && !root.info.no_passphrase
                iconName: "developer_board"
                title: root.words.sb_nvidia
                subtitle: root.words.sb_nvidia_text
                buttonText: root.words.sb_prepare
                command: ["pkexec", "/usr/bin/duxova", "--yes", "nvidia", "--secure-boot"]
                onFinished: {
                    const code = /code: (\d+)/.exec(output);
                    if (code)
                        message = root.words.nvidia_code.arg(code[1]);
                }
            }

            // Dux Shell has the switch itself, and a command that only works as the user with sudo.
            SettingsRow {
                readonly property bool unsafe: root.info.tpm_mode === "auto"
                visible: !root.info.no_passphrase
                iconName: unsafe ? "warning" : "login"
                title: root.words.login_title
                subtitle: unsafe ? root.words.login_unsafe : root.words.login_text

                DButton {
                    visible: root.info.tpm_mode !== "auto" || SettingsData.greeterAutoLogin
                    variant: "tonal"
                    text: root.words.key_settings
                    onClicked: {
                        // The way the search of the settings does it: to the switch itself, which lights up.
                        SettingsSearchService.navigateToSection("greeterAutoLogin", true);
                        PopoutService.openSettingsWithTab("greeter");
                    }
                }
            }
        }
    }

    Unlock {
        page: root
        job: tpm
    }

    Passphrase {
        page: root
        job: passphrase
    }

    Column {
        visible: root.step === 5
        width: parent.width
        spacing: root.spacing

        SettingsCard {
            title: root.words.channels_title
            visible: root.known

            SettingsRow {
                iconName: "science"
                title: root.words.channels_about
                subtitle: root.words.channels_text
            }

            Repeater {
                model: ["shell", "apps", "files", "calendar", "edit", "music", "greeter", "niri", "hyprland", "umbriel"]

                Extra {
                    id: component
                    required property string modelData
                    readonly property var channel: root.info.channels?.[modelData]
                    page: root
                    readonly property bool part: (channel?.part_of ?? "") !== ""
                    visible: channel !== undefined && (!part || root.appsOpen)
                    leading: Logo {
                        component: modelData
                        indent: part ? Theme.spacingXL : 0
                    }
                    once: false
                    button: false
                    title: channel?.title ?? ""
                    doneText: root.words.relogin_note
                    onFinished: reader.running = true

                    clickable: component.modelData === "apps"
                    Accessible.description: clickable ? root.words.per_app : ""
                    onClicked: root.appsOpen = !root.appsOpen

                    DIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: component.modelData === "apps"
                        name: root.appsOpen ? "expand_less" : "expand_more"
                        size: Theme.iconSize
                        color: Theme.surfaceVariantText
                    }
                    DButtonGroup {
                        enabled: root.jobs === 0
                        opacity: enabled || component.busy ? 1 : 0.5
                        model: component.channel?.git ? [I18n.tr("Stable"), "Git"] : [I18n.tr("Stable")]
                        currentIndex: ["stable", "git"].indexOf(component.channel?.channel ?? "stable")  // -1: not all apps the same
                        onSelectionChanged: (index, selected) => {
                            const wanted = index === 1 ? "git" : "stable";
                            if (!selected || wanted === component.channel.channel)
                                return;
                            component.command = ["pkexec", "/usr/bin/duxova", "--yes", "channel", component.modelData, wanted];
                            component.run();
                        }
                    }
                }
            }
        }

        SettingsCard {
            title: root.words.wms_title
            visible: root.known

            Repeater {
                model: ["niri", "hyprland", "mango", "sway", "labwc", "scroll", "miracle", "umbriel"]

                Extra {
                    required property string modelData
                    readonly property var wm: root.info.wms?.[modelData] ?? ({})
                    page: root
                    once: false
                    leading: Logo {
                        component: modelData
                    }
                    title: (wm.title ?? "") + (modelData === "niri" ? "  ·  " + root.words.wm_preferred : "")
                    subtitle: root.words["wm_" + modelData] + (["niri", "miracle"].includes(modelData) ? " " + root.words.needs_3d : "")
                    done: wm.default === true
                    ready: root.jobs === 0
                    buttonText: wm.installed ? root.words.make_default : root.words.install
                    command: ["pkexec", "/usr/bin/duxova", "--yes", "wm", wm.installed ? "default" : "add", modelData]
                    doneText: wm.installed ? root.words.wm_default_note : root.words.wm_note
                    onFinished: reader.running = true
                }
            }
        }
    }

    Column {
        visible: root.step === 6
        width: parent.width
        spacing: root.spacing

        SettingsCard {
            Report {
                words: root.words
                errorColor: root.errorColor
            }
        }

        SettingsCard {
            title: I18n.tr("Configure", "greeter settings section header")

            SettingsRow {
                body: Grid {
                    width: parent.width
                    columns: 2
                    spacing: Theme.spacingS

                    GreeterSettingsCard {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "display_settings"
                        title: I18n.tr("Displays", "greeter settings link")
                        description: I18n.tr("Resolution, position, scale", "greeter displays description")
                        onClicked: PopoutService.openSettingsWithTab("display_config")
                    }
                    GreeterSettingsCard {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "format_paint"
                        title: I18n.tr("Theme & colors", "greeter settings link")
                        description: I18n.tr("Dynamic colors, presets", "greeter theme description")
                        onClicked: PopoutService.openSettingsWithTab("theme")
                    }
                    GreeterSettingsCard {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "notifications"
                        title: I18n.tr("Notifications", "greeter settings link")
                        description: I18n.tr("Popup behavior, position", "greeter notifications description")
                        onClicked: PopoutService.openSettingsWithTab("notifications")
                    }
                    GreeterSettingsCard {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "toolbar"
                        title: I18n.tr("DankBar", "greeter settings link")
                        description: I18n.tr("Widgets, layout, style", "greeter dankbar description")
                        onClicked: PopoutService.openSettingsWithTab("dankbar_settings")
                    }
                }
            }
        }

        SettingsCard {
            visible: !root.guided && (root.info.certificate ?? "") !== ""

            SettingsRow {
                iconName: "workspace_premium"
                title: root.words.certificate_title
                subtitle: root.words.certificate_text
                DButton {
                    variant: "tonal"
                    text: root.words.certificate_button
                    onClicked: Qt.openUrlExternally(root.info.certificate)
                }
            }
        }

        SettingsCard {
            title: I18n.tr("Explore", "greeter explore section header")

            SettingsRow {
                body: Row {
                    width: parent.width
                    spacing: Theme.spacingS

                    GreeterQuickLink {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "menu_book"
                        title: root.words.docs
                        isExternal: true
                        onClicked: Qt.openUrlExternally("https://duxlabs.dev/docs/")
                    }
                    GreeterQuickLink {
                        width: (parent.width - Theme.spacingS) / 2
                        iconName: "palette"
                        title: I18n.tr("Themes", "greeter themes link")
                        isExternal: true
                        onClicked: Qt.openUrlExternally("https://duxlabs.dev/plugins?tab=themes")
                    }
                }
            }

            SettingsRow {
                iconName: "star"
                title: root.words.star_title
                subtitle: root.words.star_text
                DButton {
                    variant: "tonal"
                    text: root.words.star_button
                    onClicked: Qt.openUrlExternally("https://github.com/duxova/duxova")
                }
            }
        }
    }
}
