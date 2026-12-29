import AppKit
import GrantKit
import SwiftUI

enum PreviewStateMode: String, CaseIterable, Identifiable {
    case live
    case granted
    case settingsMissing
    case denied
    case timedOut

    var id: String { rawValue }

    func title(locale: GrantLocale) -> String {
        switch self {
        case .live:
            return GrantStrings.text(
                locale: locale,
                en: "Guiding",
                zhHans: "引导中",
                zhHant: "引導中",
                ja: "ガイド中",
                ko: "안내 중",
                de: "Anleitung",
                fr: "En cours",
                es: "Guiando"
            )
        case .granted:
            return GrantStrings.text(
                locale: locale,
                en: "Granted",
                zhHans: "已授权",
                zhHant: "已授權",
                ja: "許可済み",
                ko: "허용됨",
                de: "Erlaubt",
                fr: "Autorisé",
                es: "Permitido"
            )
        case .settingsMissing:
            return GrantStrings.text(
                locale: locale,
                en: "Settings Missing",
                zhHans: "未检测到设置窗口",
                zhHant: "找不到設定視窗",
                ja: "設定ウィンドウ未検出",
                ko: "설정 창 없음",
                de: "Einstellungen fehlen",
                fr: "Réglages introuvables",
                es: "Faltan Ajustes"
            )
        case .denied:
            return GrantStrings.text(
                locale: locale,
                en: "Denied",
                zhHans: "已拒绝",
                zhHant: "已拒絕",
                ja: "拒否",
                ko: "거부됨",
                de: "Verweigert",
                fr: "Refusé",
                es: "Denegado"
            )
        case .timedOut:
            return GrantStrings.text(
                locale: locale,
                en: "Timed Out",
                zhHans: "已超时",
                zhHant: "已逾時",
                ja: "タイムアウト",
                ko: "시간 초과",
                de: "Zeitüberschreitung",
                fr: "Délai dépassé",
                es: "Tiempo agotado"
            )
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    func title(locale: GrantLocale) -> String {
        switch self {
        case .system:
            return GrantStrings.text(
                locale: locale,
                en: "System",
                zhHans: "跟随系统",
                zhHant: "跟隨系統",
                ja: "システム",
                ko: "시스템",
                de: "System",
                fr: "Système",
                es: "Sistema"
            )
        case .light:
            return GrantStrings.text(
                locale: locale,
                en: "Light",
                zhHans: "浅色",
                zhHant: "淺色",
                ja: "ライト",
                ko: "라이트",
                de: "Hell",
                fr: "Clair",
                es: "Claro"
            )
        case .dark:
            return GrantStrings.text(
                locale: locale,
                en: "Dark",
                zhHans: "深色",
                zhHant: "深色",
                ja: "ダーク",
                ko: "다크",
                de: "Dunkel",
                fr: "Sombre",
                es: "Oscuro"
            )
        }
    }
}

struct PlaygroundContentView: View {
    @StateObject private var companion = CompanionPanelController()
    @State private var selectedPermission: PermissionKind = .accessibility
    @State private var simulatedOS: OSProfile = .detect()
    @State private var selectedLocale: GrantLocale = .system
    @State private var protectionScope: GrantProtectionScope = .overrideSystemProtection
    @State private var targetBundleIDInput: String = "com.apple.finder"
    @State private var previewStateMode: PreviewStateMode = .live
    @State private var appearanceMode: AppearanceMode = .system
    @State private var previewStepIndex: Int = 0
    @State private var statuses: [String: PermissionAuthorizationStatus] = [:]
    @State private var resetFeedbackMessage: String?

    private let appIcon: NSImage = NSWorkspace.shared.icon(forFile: Bundle.main.bundleURL.path)
    private let appName: String = FileManager.default.displayName(atPath: Bundle.main.bundleURL.path)
        .replacingOccurrences(of: ".app", with: "")

    private var activePlan: GuidancePlan {
        PermissionRegistry.shared.plan(
            for: selectedPermission,
            context: GuidanceContext(
                appName: appName,
                osProfile: simulatedOS,
                locale: selectedLocale,
                protectionScope: protectionScope,
                isDeniedFallback: previewStateMode == .denied
            )
        )
    }

    private var activePreviewState: GrantSessionState {
        let total = activePlan.totalSteps
        let step = min(previewStepIndex + 1, max(total, 1))
        switch previewStateMode {
        case .live:
            return .guiding(
                currentStep: step,
                totalSteps: total,
                settingsVisible: true,
                statusMessage: activePlan.steps.indices.contains(previewStepIndex)
                    ? activePlan.steps[previewStepIndex].title
                    : activePlan.systemPaneTitle
            )
        case .granted:
            return .granted(
                statusText: GrantStrings.text(
                    locale: selectedLocale,
                    en: "Authorized! Closing automatically",
                    zhHans: "已成功授权，即将自动关闭",
                    zhHant: "已成功授權，即將自動關閉",
                    ja: "許可されました。自動で閉じます",
                    ko: "허용되었습니다. 자동으로 닫힙니다",
                    de: "Erlaubt! Wird automatisch geschlossen",
                    fr: "Autorisé ! Fermeture automatique",
                    es: "¡Permitido! Se cerrará automáticamente"
                )
            )
        case .settingsMissing:
            return .failed(.settingsWindowNotDetected)
        case .denied:
            return .failed(.permissionDenied)
        case .timedOut:
            return .failed(.timedOut)
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(
                get: { selectedPermission },
                set: { newValue in
                    if let newValue {
                        selectedPermission = newValue
                        previewStepIndex = 0
                    }
                }
            )) {
                ForEach(PermissionCategory.allCases) { category in
                    Section(category.title(locale: selectedLocale)) {
                        let items = PermissionKind.standardCatalog.filter { $0.category == category }
                        ForEach(items) { permission in
                            HStack(spacing: 8) {
                                Image(systemName: permission.systemImage)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)
                                Text(GrantStrings.permissionDisplayName(
                                    for: permission,
                                    osProfile: simulatedOS,
                                    locale: selectedLocale
                                ))
                                .lineLimit(1)
                                Spacer()
                                statusDot(for: permission)
                            }
                            .tag(permission)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.visible)
            .navigationSplitViewColumnWidth(min: 248, ideal: 276)
            .toolbar {
                ToolbarItem {
                    Button {
                        Task { await refreshAllStatuses() }
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Refresh",
                                zhHans: "刷新",
                                zhHant: "重新整理",
                                ja: "更新",
                                ko: "새로 고침",
                                de: "Aktualisieren",
                                fr: "Actualiser",
                                es: "Actualizar"
                            ),
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .help(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "Refresh all public permission statuses",
                            zhHans: "刷新所有公开权限状态",
                            zhHant: "重新整理所有公開權限狀態",
                            ja: "すべての公開権限ステータスを更新",
                            ko: "모든 공개 권한 상태 새로 고침",
                            de: "Alle öffentlichen Berechtigungsstatus aktualisieren",
                            fr: "Actualiser tous les statuts d’autorisation",
                            es: "Actualizar todos los estados de permisos"
                        )
                    )
                }
            }
        } detail: {
            VStack(spacing: 0) {
                controlsBar
                Divider()
                ScrollView(.vertical) {
                    HStack(alignment: .top, spacing: 24) {
                        actionColumn
                        Spacer(minLength: 12)
                        previewColumn
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .background(Color(nsColor: .windowBackgroundColor))
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    #if DEBUG
                    Button {
                        resetDebugTCC()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Reset TCC",
                                zhHans: "重置权限",
                                zhHant: "重設權限",
                                ja: "TCC をリセット",
                                ko: "권한 재설정",
                                de: "TCC zurücksetzen",
                                fr: "Réinitialiser TCC",
                                es: "Restablecer TCC"
                            ),
                            systemImage: "arrow.counterclockwise.circle"
                        )
                    }
                    .help(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "Debug only: run tccutil reset All for GrantKitPlayground",
                            zhHans: "仅调试模式：重置 GrantKitPlayground 的 TCC 权限记录",
                            zhHant: "僅除錯模式：重設 GrantKitPlayground 的 TCC 權限記錄",
                            ja: "デバッグ専用：GrantKitPlayground の TCC をリセットします",
                            ko: "디버그 전용: GrantKitPlayground의 TCC 권한을 재설정합니다",
                            de: "Nur Debug: tccutil reset All für GrantKitPlayground ausführen",
                            fr: "Debug uniquement : exécuter tccutil reset All pour GrantKitPlayground",
                            es: "Solo depuración: ejecuta tccutil reset All para GrantKitPlayground"
                        )
                    )
                    #endif

                    Button {
                        startRealGuidance()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Start",
                                zhHans: "开始",
                                zhHant: "開始",
                                ja: "開始",
                                ko: "시작",
                                de: "Start",
                                fr: "Démarrer",
                                es: "Iniciar"
                            ),
                            systemImage: "play.fill"
                        )
                    }
                    .buttonStyle(.borderedProminent)
                    .help(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "Open System Settings and launch the side-docked guide",
                            zhHans: "打开系统设置并启动侧边引导面板",
                            zhHant: "打開系統設定並啟動側邊引導面板",
                            ja: "システム設定を開き、サイドガイドを起動",
                            ko: "시스템 설정을 열고 측면 안내 패널 실행",
                            de: "Systemeinstellungen öffnen und Anleitung starten",
                            fr: "Ouvrir les Réglages Système et lancer le guide",
                            es: "Abrir Ajustes del Sistema e iniciar la guía"
                        )
                    )
                }
            }
        }
        .preferredColorScheme(appearanceMode.colorScheme)
        .task {
            await refreshAllStatuses()
        }
        .onChange(of: selectedLocale) { _ in
            Task { await refreshAllStatuses() }
        }
        .onDisappear {
            companion.dismiss()
        }
    }

    private var parsedTargetBundleIDs: [String] {
        targetBundleIDInput
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func startRealGuidance() {
        companion.startGuidance(
            for: selectedPermission,
            osProfile: OSProfile.detect(),
            locale: selectedLocale,
            protectionScope: protectionScope,
            targetBundleIdentifiers: parsedTargetBundleIDs,
            openSystemSettings: true,
            checkLiveStatus: true,
            onGranted: {
                Task { await refreshAllStatuses() }
            }
        )
    }

    private var controlsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                Picker(
                    GrantStrings.text(
                        locale: selectedLocale,
                        en: "OS",
                        zhHans: "系统版本",
                        zhHant: "系統版本",
                        ja: "OS",
                        ko: "OS",
                        de: "OS",
                        fr: "OS",
                        es: "SO"
                    ),
                    selection: $simulatedOS
                ) {
                    ForEach(OSProfile.allCases) { profile in
                        Text(profile.displayName(locale: selectedLocale)).tag(profile)
                    }
                }
                .fixedSize()
                .onChange(of: simulatedOS) { _ in previewStepIndex = 0 }

                Picker(
                    GrantStrings.text(
                        locale: selectedLocale,
                        en: "Language",
                        zhHans: "语言",
                        zhHant: "語言",
                        ja: "言語",
                        ko: "언어",
                        de: "Sprache",
                        fr: "Langue",
                        es: "Idioma"
                    ),
                    selection: $selectedLocale
                ) {
                    ForEach(GrantLocale.allCases) { locale in
                        Text(locale.displayName(in: selectedLocale)).tag(locale)
                    }
                }
                .fixedSize()

                Picker(
                    GrantStrings.text(
                        locale: selectedLocale,
                        en: "State",
                        zhHans: "状态",
                        zhHant: "狀態",
                        ja: "状態",
                        ko: "상태",
                        de: "Status",
                        fr: "État",
                        es: "Estado"
                    ),
                    selection: $previewStateMode
                ) {
                    ForEach(PreviewStateMode.allCases) { mode in
                        Text(mode.title(locale: selectedLocale)).tag(mode)
                    }
                }
                .fixedSize()

                Picker(
                    GrantStrings.text(
                        locale: selectedLocale,
                        en: "Theme",
                        zhHans: "外观",
                        zhHant: "外觀",
                        ja: "外観",
                        ko: "화면 모드",
                        de: "Erscheinungsbild",
                        fr: "Apparence",
                        es: "Apariencia"
                    ),
                    selection: $appearanceMode
                ) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title(locale: selectedLocale)).tag(mode)
                    }
                }
                .fixedSize()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .background(.bar)
    }

    private var actionColumn: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(GrantStrings.permissionDisplayName(
                    for: selectedPermission,
                    osProfile: simulatedOS,
                    locale: selectedLocale
                ))
                .font(.title2.bold())

                let status = statuses[selectedPermission.id] ?? .notDetermined
                Label(
                    status.label(locale: selectedLocale),
                    systemImage: status.isGranted ? "checkmark.seal.fill" : "clock.badge.exclamationmark"
                )
                .font(.subheadline.weight(.medium))
                .foregroundStyle(status.isGranted ? .green : .orange)
            }

            if selectedPermission == .accessibility && simulatedOS == .macOS27_3Plus {
                GroupBox(
                    GrantStrings.text(
                        locale: selectedLocale,
                        en: "macOS 27.3 Scope",
                        zhHans: "macOS 27.3 授权范围",
                        zhHant: "macOS 27.3 授權範圍",
                        ja: "macOS 27.3 の範囲",
                        ko: "macOS 27.3 범위",
                        de: "macOS 27.3-Bereich",
                        fr: "Portée macOS 27.3",
                        es: "Alcance macOS 27.3"
                    )
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Scope",
                                zhHans: "范围",
                                zhHant: "範圍",
                                ja: "範囲",
                                ko: "범위",
                                de: "Bereich",
                                fr: "Portée",
                                es: "Alcance"
                            ),
                            selection: $protectionScope
                        ) {
                            ForEach(GrantProtectionScope.allCases) { scope in
                                Text(scope.displayName(locale: selectedLocale)).tag(scope)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .onChange(of: protectionScope) { _ in
                            Task { await refreshAllStatuses() }
                        }

                        if protectionScope == .selectSpecificApps {
                            TextField("com.apple.finder, com.apple.Safari", text: $targetBundleIDInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.caption.monospaced())
                                .onSubmit {
                                    Task { await refreshAllStatuses() }
                                }
                        }
                    }
                    .padding(6)
                }
            }

            GroupBox(
                GrantStrings.text(
                    locale: selectedLocale,
                    en: "Side-Docked Companion Actions",
                    zhHans: "侧边伴随引导操作",
                    zhHant: "側邊伴隨引導操作",
                    ja: "サイドガイド操作",
                    ko: "측면 안내 패널 동작",
                    de: "Aktionen für Seitenanleitung",
                    fr: "Actions du panneau latéral",
                    es: "Acciones del panel lateral"
                )
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        startRealGuidance()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Start Guidance in Settings",
                                zhHans: "开始授权并弹出侧边引导",
                                zhHant: "開始授權並彈出側邊引導",
                                ja: "設定を開いてガイドを開始",
                                ko: "설정에서 안내 시작",
                                de: "Anleitung in Einstellungen starten",
                                fr: "Lancer le guide dans Réglages",
                                es: "Iniciar guía en Ajustes"
                            ),
                            systemImage: "play.fill"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        companion.startGuidance(
                            for: selectedPermission,
                            osProfile: simulatedOS,
                            locale: selectedLocale,
                            protectionScope: protectionScope,
                            openSystemSettings: false,
                            checkLiveStatus: false
                        )
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Float Panel Preview Only",
                                zhHans: "仅弹出浮动引导预览",
                                zhHant: "僅彈出浮動引導預覽",
                                ja: "ガイドパネルのみプレビュー",
                                ko: "부동 안내 패널만 미리보기",
                                de: "Nur Schwebepanel-Vorschau",
                                fr: "Aperçu du panneau flottant seul",
                                es: "Solo vista previa flotante"
                            ),
                            systemImage: "sidebar.right"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        companion.dismiss()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                en: "Dismiss Floating Panel",
                                zhHans: "关闭浮动面板",
                                zhHant: "關閉浮動面板",
                                ja: "フローティングパネルを閉じる",
                                ko: "부동 패널 닫기",
                                de: "Schwebepanel schließen",
                                fr: "Fermer le panneau flottant",
                                es: "Cerrar panel flotante"
                            ),
                            systemImage: "xmark.circle"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(8)
            }

            GroupBox(
                GrantStrings.text(
                    locale: selectedLocale,
                    en: "Runtime Info",
                    zhHans: "运行信息",
                    zhHant: "執行資訊",
                    ja: "実行情報",
                    ko: "실행 정보",
                    de: "Laufzeitinfos",
                    fr: "Infos d’exécution",
                    es: "Información de ejecución"
                )
            ) {
                let yesNo = activePlan.supportsAppDrag
                    ? GrantStrings.text(
                        locale: selectedLocale,
                        en: "Yes",
                        zhHans: "是",
                        zhHant: "是",
                        ja: "はい",
                        ko: "예",
                        de: "Ja",
                        fr: "Oui",
                        es: "Sí"
                    )
                    : GrantStrings.text(
                        locale: selectedLocale,
                        en: "No",
                        zhHans: "否",
                        zhHant: "否",
                        ja: "いいえ",
                        ko: "아니요",
                        de: "Nein",
                        fr: "Non",
                        es: "No"
                    )

                VStack(alignment: .leading, spacing: 6) {
                    Text(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "Detected Host OS: \(OSProfile.detect().displayName(locale: selectedLocale))",
                            zhHans: "当前系统版本：\(OSProfile.detect().displayName(locale: selectedLocale))",
                            zhHant: "目前系統版本：\(OSProfile.detect().displayName(locale: selectedLocale))",
                            ja: "検出された OS：\(OSProfile.detect().displayName(locale: selectedLocale))",
                            ko: "감지된 호스트 OS: \(OSProfile.detect().displayName(locale: selectedLocale))",
                            de: "Erkanntes OS: \(OSProfile.detect().displayName(locale: selectedLocale))",
                            fr: "OS détecté : \(OSProfile.detect().displayName(locale: selectedLocale))",
                            es: "SO detectado: \(OSProfile.detect().displayName(locale: selectedLocale))"
                        )
                    )
                    Text(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "App Path: \(Bundle.main.bundleURL.path)",
                            zhHans: "应用路径：\(Bundle.main.bundleURL.path)",
                            zhHant: "App 路徑：\(Bundle.main.bundleURL.path)",
                            ja: "アプリパス：\(Bundle.main.bundleURL.path)",
                            ko: "앱 경로: \(Bundle.main.bundleURL.path)",
                            de: "App-Pfad: \(Bundle.main.bundleURL.path)",
                            fr: "Chemin de l’app : \(Bundle.main.bundleURL.path)",
                            es: "Ruta de la app: \(Bundle.main.bundleURL.path)"
                        )
                    )
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    Text(
                        GrantStrings.text(
                            locale: selectedLocale,
                            en: "Steps: \(activePlan.totalSteps) · Drag Enabled: \(yesNo)",
                            zhHans: "步骤数：\(activePlan.totalSteps) · 支持拖拽：\(yesNo)",
                            zhHant: "步驟數：\(activePlan.totalSteps) · 支援拖曳：\(yesNo)",
                            ja: "ステップ数：\(activePlan.totalSteps) · ドラッグ対応：\(yesNo)",
                            ko: "단계 수: \(activePlan.totalSteps) · 드래그 지원: \(yesNo)",
                            de: "Schritte: \(activePlan.totalSteps) · Drag aktiv: \(yesNo)",
                            fr: "Étapes : \(activePlan.totalSteps) · Glisser actif : \(yesNo)",
                            es: "Pasos: \(activePlan.totalSteps) · Arrastre activo: \(yesNo)"
                        )
                    )
                    .foregroundStyle(.secondary)
                    if let resetFeedbackMessage {
                        Text(resetFeedbackMessage)
                            .font(.caption.monospaced())
                            .foregroundStyle(resetFeedbackMessage.hasPrefix("✓") ? .green : .orange)
                            .textSelection(.enabled)
                    }
                }
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: 420)
    }

    private var previewColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(
                GrantStrings.text(
                    locale: selectedLocale,
                    en: "Live Side-Panel Preview",
                    zhHans: "侧边面板实时预览",
                    zhHant: "側邊面板即時預覽",
                    ja: "サイドパネルのライブプレビュー",
                    ko: "측면 패널 실시간 미리보기",
                    de: "Live-Vorschau des Seitenpanels",
                    fr: "Aperçu en direct du panneau",
                    es: "Vista previa del panel lateral"
                )
            )
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            CompanionGuideView(
                plan: activePlan,
                sessionState: activePreviewState,
                activeStepIndex: min(previewStepIndex, max(activePlan.totalSteps - 1, 0)),
                locale: selectedLocale,
                appURL: Bundle.main.bundleURL,
                appIcon: appIcon,
                appName: appName,
                onSelectStep: { index in
                    previewStepIndex = index
                },
                onReopenSettings: {
                    startRealGuidance()
                },
                onRecheck: {
                    Task { await refreshAllStatuses() }
                },
                onClose: {
                    previewStateMode = .live
                    previewStepIndex = 0
                }
            )
            .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        }
    }

    private func statusDot(for permission: PermissionKind) -> some View {
        let status = statuses[permission.id] ?? .notDetermined
        let color: Color = {
            switch status {
            case .granted: .green
            case .denied: .red
            case .requiresApproval: .orange
            case .notDetermined: .secondary.opacity(0.45)
            case .unavailable: .gray.opacity(0.35)
            }
        }()
        return Circle()
            .fill(color)
            .frame(width: 8, height: 8)
    }

    private func refreshAllStatuses() async {
        let bundleIDs = parsedTargetBundleIDs
        for permission in PermissionKind.standardCatalog {
            statuses[permission.id] = await PermissionChecker.status(
                for: permission,
                protectionScope: protectionScope,
                targetBundleIdentifiers: bundleIDs,
                locale: selectedLocale
            )
        }
    }

    #if DEBUG
    /// Debug-only helper to clear GrantKitPlayground's TCC entries so first-time prompts can be re-tested.
    private func resetDebugTCC() {
        companion.dismiss()
        let bundleID = Bundle.main.bundleIdentifier ?? "studio.slippindylan.GrantKitPlayground"
        let bundlePath = Bundle.main.bundleURL.path

        Task {
            let message = await Task.detached(priority: .userInitiated) {
                Self.runDebugTCCReset(bundleID: bundleID, bundlePath: bundlePath)
            }.value
            resetFeedbackMessage = message
            await refreshAllStatuses()
        }
    }

    private nonisolated static func runDebugTCCReset(bundleID: String, bundlePath: String) -> String {
        // Ensure LaunchServices knows about the current app bundle before calling `tccutil`.
        let lsregisterPath = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
        let register = Process()
        let registerPipe = Pipe()
        register.executableURL = URL(fileURLWithPath: lsregisterPath)
        register.arguments = ["-f", bundlePath]
        register.standardOutput = registerPipe
        register.standardError = registerPipe

        do {
            try register.run()
            let registerData = registerPipe.fileHandleForReading.readDataToEndOfFile()
            register.waitUntilExit()
            if register.terminationStatus != 0 {
                let output = String(data: registerData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return "✗ lsregister exit \(register.terminationStatus): \(output)"
            }
        } catch {
            return "✗ Failed to run lsregister: \(error.localizedDescription)"
        }

        let process = Process()
        let outputPipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        process.arguments = ["reset", "All", bundleID]
        process.standardOutput = outputPipe
        process.standardError = outputPipe

        do {
            try process.run()
            let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let output = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if process.terminationStatus == 0 {
                return "✓ \(output.isEmpty ? "TCC reset succeeded" : output)"
            } else {
                return "✗ tccutil exit \(process.terminationStatus): \(output)"
            }
        } catch {
            return "✗ Failed to run tccutil: \(error.localizedDescription)"
        }
    }
    #endif
}
