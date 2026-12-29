import AppKit
import SwiftUI

/// Renders an original, pure-SwiftUI miniature macOS System Settings stage
/// synchronized with the active step index of the guidance plan.
public struct MiniatureStageView: View {
    public let archetype: StageArchetype
    public let phase: Int
    public let locale: GrantLocale
    public let appIcon: NSImage
    public let appName: String
    public let systemPaneTitle: String
    public let osProfile: OSProfile

    public init(
        archetype: StageArchetype,
        phase: Int,
        locale: GrantLocale,
        appIcon: NSImage,
        appName: String,
        systemPaneTitle: String = "",
        osProfile: OSProfile = .detect()
    ) {
        self.archetype = archetype
        self.phase = phase
        self.locale = locale
        self.appIcon = appIcon
        self.appName = appName
        self.systemPaneTitle = systemPaneTitle
        self.osProfile = osProfile
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .windowBackgroundColor).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                )

            switch archetype {
            case .protectionOverride273(let scope):
                ProtectionOverride273Stage(
                    phase: phase,
                    scope: scope,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName
                )
            case .legacyListAdd(let supportsDrag):
                LegacyListStage(
                    phase: phase,
                    supportsDrag: supportsDrag,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle.isEmpty
                        ? GrantStrings.text(
                            locale: locale,
                            en: "Privacy & Security",
                            zhHans: "隐私与安全",
                            zhHant: "隱私權與安全性",
                            ja: "プライバシーとセキュリティ",
                            ko: "개인정보 보호 및 보안",
                            de: "Datenschutz & Sicherheit",
                            fr: "Confidentialité et sécurité",
                            es: "Privacidad y seguridad"
                        )
                        : systemPaneTitle
                )
            case .fullDiskAccess(let supportsDrag):
                LegacyListStage(
                    phase: phase,
                    supportsDrag: supportsDrag,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle.isEmpty
                        ? GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: osProfile, locale: locale)
                        : systemPaneTitle
                )
            case .promptThenSettings:
                PromptThenSettingsStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle
                )
            case .loginItemToggle:
                LoginItemStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    osProfile: osProfile
                )
            case .openAtLoginToggle:
                OpenAtLoginStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName
                )
            case .finderExtensionToggle(let extensionName):
                FinderExtensionStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    extensionName: extensionName
                )
            case .nativePrompt(let deniedFallback):
                NativePromptStage(
                    phase: phase,
                    deniedFallback: deniedFallback,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle
                )
            }
        }
        .frame(width: 328, height: 186)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - 1. macOS 27.3 System & App Protection Override (4-Phase Theater)

private struct ProtectionOverride273Stage: View {
    let phase: Int
    let scope: GrantProtectionScope
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    @State private var unlockedRows: Int = 0
    @State private var touchIDPulse: Bool = false

    var body: some View {
        ZStack {
            switch phase {
            case 0:
                plusMenuScene
                    .transition(.opacity)
            case 1:
                scopeSheetScene
                    .transition(.opacity)
            case 2:
                if scope == .overrideSystemProtection {
                    fiveConfirmRowsScene
                        .transition(.opacity)
                } else {
                    selectTargetAppsScene
                        .transition(.opacity)
                }
            default:
                touchIDScene
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: "\(phase)-\(scope.rawValue)") {
            guard phase == 2, scope == .overrideSystemProtection else {
                if phase == 3 {
                    animateTouchID()
                }
                return
            }
            unlockedRows = 0
            while !Task.isCancelled {
                for step in 1...5 {
                    try? await Task.sleep(for: .milliseconds(450))
                    guard !Task.isCancelled else { return }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        unlockedRows = step
                    }
                }
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    unlockedRows = 0
                }
            }
        }
    }

    // Phase 0: Click "+" -> Recently Requested -> App
    private var plusMenuScene: some View {
        ZStack(alignment: .bottomLeading) {
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "hand.raised.shield.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(GrantStrings.accessibilityPaneTitle(for: .macOS27_3Plus, locale: locale))
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.04))

                VStack(spacing: 5) {
                    miniAppRow(icon: "app.fill", tint: .secondary, name: "LaunchOS.app")
                    miniAppRow(icon: "keyboard.fill", tint: .secondary, name: "BetterMouse.app")
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)

                Spacer()

                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.primary.opacity(0.1))
                            .frame(width: 22, height: 18)
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .overlay(TargetPulseRing(cornerRadius: 5))

                    Image(systemName: "minus")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }

            // Popover menu above "+"
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Choose App…",
                        zhHans: "选取App…",
                        zhHant: "選擇 App⋯",
                        ja: "アプリを選択…",
                        ko: "앱 선택…",
                        de: "App auswählen …",
                        fr: "Choisir une app…",
                        es: "Seleccionar app…"
                    )
                )
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.top, 5)
                Divider()
                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Recently Requested",
                        zhHans: "最近请求",
                        zhHant: "最近要求",
                        ja: "最近の要求",
                        ko: "최근 요청",
                        de: "Zuletzt angefordert",
                        fr: "Demande récente",
                        es: "Solicitudes recientes"
                    )
                )
                .font(.system(size: 8.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.horizontal, 8)

                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 15, height: 15)
                        .clipShape(RoundedRectangle(cornerRadius: 3.5))
                    Text("\(appName).app")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.accentColor))
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
            }
            .frame(width: 168)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )
            .padding(.leading, 12)
            .padding(.bottom, 32)

            MiniatureCursor(position: CGPoint(x: 112, y: 132), isClicking: true)
        }
    }

    // Phase 1: "Choose Apps" (blue) vs "Override System Protections" (gray bottom-left)
    private var scopeSheetScene: some View {
        ZStack {
            VStack(spacing: 10) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Choose apps \(appName) can control",
                        zhHans: "选取“\(appName).app”可控制的 App",
                        zhHant: "選擇「\(appName).app」可控制的 App",
                        ja: "\(appName) が制御できるアプリを選択",
                        ko: "\(appName)이(가) 제어할 앱 선택",
                        de: "Apps wählen, die „\(appName)“ steuert",
                        fr: "Apps contrôlables par \(appName)",
                        es: "Elige qué apps controla \(appName)"
                    )
                )
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.78)

                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Pick specific apps or override system protections.",
                        zhHans: "可选择特定 App，或覆盖系统保护以全局控制。",
                        zhHant: "可選擇特定 App，或覆蓋系統防護以全域控制。",
                        ja: "特定のアプリを選ぶか、システム保護を上書きします。",
                        ko: "특정 앱을 선택하거나 시스템 보호를 오버라이드합니다.",
                        de: "Wähle Apps oder umgehe Schutzfunktionen.",
                        fr: "Choisissez des apps ou ignorez les protections.",
                        es: "Elige apps o anula las protecciones."
                    )
                )
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 10)

                Spacer(minLength: 4)

                HStack(spacing: 6) {
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Override",
                            zhHans: "覆盖系统保护",
                            zhHant: "覆蓋系統防護",
                            ja: "保護を上書き",
                            ko: "오버라이드",
                            de: "Umgehen",
                            fr: "Ignorer",
                            es: "Anular"
                        )
                    )
                    .font(.system(size: 9.5, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.12)))
                    .overlay(
                        Group {
                            if scope == .overrideSystemProtection {
                                TargetPulseRing(color: .orange, cornerRadius: 7)
                            }
                        }
                    )

                    Spacer(minLength: 4)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Cancel",
                            zhHans: "取消",
                            zhHant: "取消",
                            ja: "キャンセル",
                            ko: "취소",
                            de: "Abbrechen",
                            fr: "Annuler",
                            es: "Cancelar"
                        )
                    )
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Choose Apps",
                            zhHans: "选取App",
                            zhHant: "選擇App",
                            ja: "アプリを選択",
                            ko: "앱 선택",
                            de: "Apps wählen",
                            fr: "Choisir des apps",
                            es: "Seleccionar apps"
                        )
                    )
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                    .overlay(
                        Group {
                            if scope == .selectSpecificApps {
                                TargetPulseRing(color: .white, cornerRadius: 7)
                            }
                        }
                    )
                }
            }
            .padding(14)
            .frame(width: 296, height: 154)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(
                position: scope == .overrideSystemProtection
                    ? CGPoint(x: 74, y: 141)
                    : CGPoint(x: 248, y: 141),
                isClicking: true
            )
        }
    }

    // Phase 2: 5 red-lock warning rows -> click "OK / 好" one by one -> red "Allow Override" lights up
    private var fiveConfirmRowsScene: some View {
        let labels: [String] = {
            switch locale.resolvedLanguage {
            case .en:
                return ["Read & export all data", "Hidden & deleted photos", "Browse history as you", "Control Mac & settings", "Read & monitor all input"]
            case .zhHans:
                return ["读取与导出所有数据", "访问隐藏/最近删除照片", "查看历史并代为浏览", "控制 Mac、App 和设置", "读取并监控所有输入内容"]
            case .zhHant:
                return ["讀取與匯出所有資料", "取用隱藏/最近刪除照片", "檢視紀錄並代為瀏覽", "控制 Mac、App 與設定", "讀取並監控所有輸入內容"]
            case .ja:
                return ["全データの読み取りと書き出し", "非表示・最近削除した写真", "履歴閲覧と代理ブラウズ", "Mac・アプリ・設定の制御", "すべての入力の読み取り・監視"]
            case .ko:
                return ["모든 데이터 읽기 및 내보내기", "가려짐/최근 삭제된 사진", "방문 기록 보기 및 대신 탐색", "Mac, 앱 및 설정 제어", "모든 입력 읽기 및 모니터링"]
            case .de:
                return ["Alle Daten lesen & exportieren", "Ausgeblendete/gelöschte Fotos", "Verlauf ansehen & surfen", "Mac, Apps & Einstellungen steuern", "Alle Eingaben lesen & überwachen"]
            case .fr:
                return ["Lire et exporter les données", "Photos masquées/supprimées", "Historique et navigation", "Contrôler le Mac et les réglages", "Lire et surveiller les entrées"]
            case .es:
                return ["Leer y exportar los datos", "Fotos ocultas/eliminadas", "Historial y navegación", "Controlar Mac y ajustes", "Leer y supervisar entradas"]
            }
        }()
        let allUnlocked = unlockedRows >= 5

        return ZStack {
            VStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { idx in
                    let isUnlocked = idx < unlockedRows
                    HStack(spacing: 7) {
                        Image(systemName: isUnlocked ? "lock.open.fill" : "lock.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(isUnlocked ? .red : .secondary)
                            .frame(width: 12)

                        Text(labels[idx])
                            .font(.system(size: 9, weight: isUnlocked ? .medium : .regular))
                            .foregroundStyle(isUnlocked ? .primary : .secondary)
                            .lineLimit(1)

                        Spacer()

                        Text(
                            isUnlocked
                                ? GrantStrings.text(
                                    locale: locale,
                                    en: "Undo",
                                    zhHans: "撤销",
                                    zhHant: "還原",
                                    ja: "取り消す",
                                    ko: "실행 취소",
                                    de: "Widerrufen",
                                    fr: "Annuler",
                                    es: "Deshacer"
                                )
                                : GrantStrings.text(
                                    locale: locale,
                                    en: "OK",
                                    zhHans: "好",
                                    zhHant: "好",
                                    ja: "OK",
                                    ko: "확인",
                                    de: "OK",
                                    fr: "OK",
                                    es: "Aceptar"
                                )
                        )
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(isUnlocked ? .secondary : .primary)
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(isUnlocked ? Color.primary.opacity(0.08) : Color.accentColor.opacity(0.22))
                        )
                        .overlay(
                            Group {
                                if idx == unlockedRows {
                                    TargetPulseRing(color: .orange, cornerRadius: 5)
                                }
                            }
                        )
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(isUnlocked ? Color.red.opacity(0.07) : Color.primary.opacity(0.035))
                    )
                }

                Spacer(minLength: 4)

                HStack(spacing: 8) {
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Allow System & App Protection Override",
                            zhHans: "允许系统与App保护覆盖",
                            zhHant: "允許覆蓋系統與App防護",
                            ja: "システムとアプリの保護の上書きを許可",
                            ko: "‘시스템 및 앱 보호 기능 오버라이드’ 허용",
                            de: "Schutzfunktionen umgehen erlauben",
                            fr: "Autoriser le contournement",
                            es: "Permitir anular protecciones"
                        )
                    )
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(allUnlocked ? .white : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(allUnlocked ? Color.red : Color.primary.opacity(0.1))
                    )
                    .overlay(
                        Group {
                            if allUnlocked {
                                TargetPulseRing(color: .red, cornerRadius: 7)
                            }
                        }
                    )

                    Spacer(minLength: 4)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Cancel",
                            zhHans: "取消",
                            zhHant: "取消",
                            ja: "キャンセル",
                            ko: "취소",
                            de: "Abbrechen",
                            fr: "Annuler",
                            es: "Cancelar"
                        )
                    )
                    .font(.system(size: 8.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                }
            }
            .padding(12)

            let cursorPoint = allUnlocked
                ? CGPoint(x: 78, y: 162)
                : CGPoint(x: 288, y: CGFloat(24 + min(unlockedRows, 4) * 25))
            MiniatureCursor(position: cursorPoint, isClicking: true)
        }
    }

    // Phase 2 (selectSpecificApps): pick individual apps to control instead of full override
    private var selectTargetAppsScene: some View {
        let candidates = ["Finder.app", "Safari.app", "Terminal.app"]

        return ZStack {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Select apps to control",
                            zhHans: "勾选允许控制的 App",
                            zhHant: "勾選允許控制的 App",
                            ja: "制御を許可するアプリを選択",
                            ko: "제어를 허용할 앱 선택",
                            de: "Steuerbare Apps wählen",
                            fr: "Apps autorisées",
                            es: "Apps permitidas"
                        )
                    )
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                    Spacer()
                }

                VStack(spacing: 4) {
                    ForEach(Array(candidates.enumerated()), id: \.offset) { idx, name in
                        let checked = idx < 2
                        HStack(spacing: 7) {
                            Image(systemName: checked ? "checkmark.square.fill" : "square")
                                .font(.system(size: 11))
                                .foregroundStyle(checked ? Color.accentColor : Color.secondary)
                            Text(name)
                                .font(.system(size: 9.5, weight: checked ? .medium : .regular))
                                .foregroundStyle(checked ? .primary : .secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(checked ? Color.accentColor.opacity(0.1) : Color.primary.opacity(0.035))
                        )
                    }
                }

                Spacer(minLength: 2)

                HStack {
                    Spacer()
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Cancel",
                            zhHans: "取消",
                            zhHant: "取消",
                            ja: "キャンセル",
                            ko: "취소",
                            de: "Abbrechen",
                            fr: "Annuler",
                            es: "Cancelar"
                        )
                    )
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Save",
                            zhHans: "存储",
                            zhHant: "儲存",
                            ja: "保存",
                            ko: "저장",
                            de: "Sichern",
                            fr: "Enregistrer",
                            es: "Guardar"
                        )
                    )
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                    .overlay(TargetPulseRing(color: .white, cornerRadius: 7))
                }
            }
            .padding(14)
            .frame(width: 288, height: 152)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(position: CGPoint(x: 262, y: 142), isClicking: true)
        }
    }

    // Phase 3: Touch ID ripple -> Ready
    private var touchIDScene: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.red.opacity(touchIDPulse ? 0.0 : 0.45), lineWidth: 2.5)
                    .frame(width: 56, height: 56)
                    .scaleEffect(touchIDPulse ? 1.5 : 0.85)
                    .animation(.easeOut(duration: 1.25).repeatForever(autoreverses: false), value: touchIDPulse)

                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 58, height: 58)

                Image(systemName: "touchid")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(.red)
            }

            Text(
                GrantStrings.text(
                    locale: locale,
                    en: "Use Touch ID or password to finish",
                    zhHans: "按触控 ID 或输入密码完成授权",
                    zhHant: "使用 Touch ID 或密碼完成授權",
                    ja: "Touch ID またはパスワードで完了",
                    ko: "Touch ID 또는 암호로 완료",
                    de: "Touch ID oder Passwort verwenden",
                    fr: "Touch ID ou mot de passe requis",
                    es: "Usa Touch ID o contraseña"
                )
            )
            .font(.system(size: 11, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 12)
        }
    }

    private func animateTouchID() {
        touchIDPulse = false
        DispatchQueue.main.async {
            touchIDPulse = true
        }
    }

    private func miniAppRow(icon: String, tint: Color, name: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(tint)
                .frame(width: 14)
            Text(name)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}

// MARK: - 2. Classic / Full Disk Access List Stage

private struct LegacyListStage: View {
    let phase: Int
    let supportsDrag: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    var showsPlusButton: Bool = true

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(paneLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)

                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 20, height: 20)
                            .clipShape(RoundedRectangle(cornerRadius: 4.5))
                        Text(appName)
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                        miniSwitch(isOn: phase >= 1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(phase >= 1 ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.05))
                    )
                    .overlay(
                        Group {
                            if phase == 1 {
                                TargetPulseRing(cornerRadius: 8)
                            }
                        }
                    )
                    .opacity(phase == 0 && supportsDrag ? 0.45 : 1.0)
                    .offset(y: phase == 0 && supportsDrag ? 22 : 0)

                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 20, height: 20)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.primary.opacity(0.1))
                            .frame(width: 84, height: 8)
                        Spacer()
                        miniSwitch(isOn: false)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .padding(.horizontal, 12)

                Spacer()

                if phase >= 2 {
                    HStack(spacing: 6) {
                        Image(systemName: "touchid")
                            .font(.system(size: 14))
                            .foregroundStyle(.green)
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Confirm with Touch ID",
                                zhHans: "输入密码或触控 ID 确认",
                                zhHant: "使用 Touch ID 或密碼確認",
                                ja: "Touch ID で確認",
                                ko: "Touch ID로 확인",
                                de: "Mit Touch ID bestätigen",
                                fr: "Confirmer avec Touch ID",
                                es: "Confirmar con Touch ID"
                            )
                        )
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.green)
                        .lineLimit(1)
                    }
                    .padding(.bottom, 12)
                } else if showsPlusButton {
                    HStack {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)))
                            .overlay(
                                Group {
                                    if phase == 0 && !supportsDrag {
                                        TargetPulseRing(cornerRadius: 5)
                                    }
                                }
                            )
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }

            if phase == 0 && showsPlusButton {
                MiniatureCursor(
                    position: supportsDrag ? CGPoint(x: 150, y: 72) : CGPoint(x: 24, y: 162),
                    isClicking: true
                )
            } else if phase == 1 {
                MiniatureCursor(position: CGPoint(x: 274, y: 58), isClicking: true)
            }
        }
    }

    private func miniSwitch(isOn: Bool) -> some View {
        Capsule()
            .fill(isOn ? Color.accentColor : Color.primary.opacity(0.18))
            .frame(width: 28, height: 16)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .frame(width: 12, height: 12)
                    .padding(2)
            }
    }
}

// MARK: - 3. Prompt-Then-Settings Stage (Screen Recording / Input Monitoring)

private struct PromptThenSettingsStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    var body: some View {
        if phase == 0 {
            ZStack {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.orange)
                            Circle()
                                .fill(Color.red)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 1.5)
                                        .frame(width: 6, height: 6)
                                )
                                .offset(x: 3, y: 2)
                        }
                        .frame(width: 36, height: 36)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(
                                GrantStrings.text(
                                    locale: locale,
                                    en: "\(appName) requests \(paneLabel)",
                                    zhHans: "“\(appName)”请求「\(paneLabel)」",
                                    zhHant: "「\(appName)」要求「\(paneLabel)」",
                                    ja: "\(appName) が「\(paneLabel)」を要求",
                                    ko: "\(appName)이(가) ‘\(paneLabel)’ 요청",
                                    de: "„\(appName)“ fragt „\(paneLabel)“ an",
                                    fr: "\(appName) demande « \(paneLabel) »",
                                    es: "\(appName) solicita «\(paneLabel)»"
                                )
                            )
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

                            Text(
                                GrantStrings.text(
                                    locale: locale,
                                    en: "Skip the blue Deny button and click Open System Settings.",
                                    zhHans: "不要点蓝色「拒绝」，请点左侧「打开系统设置」。",
                                    zhHant: "不要按藍色「拒絕」，請按左側「打開系統設定」。",
                                    ja: "「拒否」ではなく「“システム設定”を開く」をクリック。",
                                    ko: "파란 ‘거부’ 대신 ‘시스템 설정 열기’를 클릭하세요.",
                                    de: "Klicke auf „Systemeinstellungen öffnen“, nicht auf „Verweigern“.",
                                    fr: "Cliquez sur « Ouvrir les Réglages Système ».",
                                    es: "Pulsa «Abrir Ajustes del Sistema» en lugar de «Denegar»."
                                )
                            )
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 6) {
                        Spacer(minLength: 2)

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Open System Settings",
                                zhHans: "打开系统设置",
                                zhHant: "打開系統設定",
                                ja: "“システム設定”を開く",
                                ko: "시스템 설정 열기",
                                de: "Systemeinstellungen öffnen",
                                fr: "Ouvrir les Réglages Système",
                                es: "Abrir Ajustes del Sistema"
                            )
                        )
                        .font(.system(size: 9.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.12)))
                        .overlay(TargetPulseRing(color: .orange, cornerRadius: 7))

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Deny",
                                zhHans: "拒绝",
                                zhHant: "拒絕",
                                ja: "拒否",
                                ko: "거부",
                                de: "Verweigern",
                                fr: "Refuser",
                                es: "Denegar"
                            )
                        )
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.55)))
                    }
                }
                .padding(14)
                .frame(width: 296, height: 128)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
                )

                MiniatureCursor(position: CGPoint(x: 196, y: 126), isClicking: true)
            }
        } else {
            LegacyListStage(
                phase: 1,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel,
                showsPlusButton: false
            )
        }
    }
}

// MARK: - 4. Login Items & Background Services Stage

private struct LoginItemStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let osProfile: OSProfile

    private var sectionHeader: String {
        if osProfile == .macOS27_3Plus {
            return GrantStrings.text(
                locale: locale,
                en: "Background App Activity",
                zhHans: "后台App活动",
                zhHant: "背景App活動",
                ja: "アプリのバックグラウンドでのアクティビティ",
                ko: "백그라운드 앱 활동",
                de: "App-Hintergrundaktivitäten",
                fr: "Activité des apps en arrière-plan",
                es: "Actividad de apps en segundo plano"
            )
        }
        return GrantStrings.text(
            locale: locale,
            en: "Allow in the Background",
            zhHans: "允许在后台",
            zhHant: "允許在背景執行",
            ja: "バックグラウンドでの実行を許可",
            ko: "백그라운드에서 허용",
            de: "Im Hintergrund erlauben",
            fr: "Autoriser en arrière-plan",
            es: "Permitir en segundo plano"
        )
    }

    var body: some View {
        ZStack {
            VStack(spacing: 7) {
                HStack {
                    Text(sectionHeader)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)

                mockRow(name: "Discord.app", active: true)

                HStack(spacing: 9) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 22, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(appName).app")
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Circle()
                                .fill(phase >= 1 ? Color.green : Color.secondary.opacity(0.45))
                                .frame(width: 6, height: 6)
                            Text(
                                phase >= 1
                                    ? GrantStrings.text(
                                        locale: locale,
                                        en: "Running in background",
                                        zhHans: "正在后台运行",
                                        zhHant: "正在背景執行",
                                        ja: "バックグラウンドで実行中",
                                        ko: "백그라운드에서 실행 중",
                                        de: "Läuft im Hintergrund",
                                        fr: "Actif en arrière-plan",
                                        es: "En segundo plano"
                                    )
                                    : GrantStrings.text(
                                        locale: locale,
                                        en: "Not running",
                                        zhHans: "未在后台运行",
                                        zhHant: "未在背景執行",
                                        ja: "実行されていません",
                                        ko: "실행 중이 아님",
                                        de: "Nicht aktiv",
                                        fr: "Inactif",
                                        es: "Inactivo"
                                    )
                            )
                            .font(.system(size: 8.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        }
                    }

                    Spacer()

                    Capsule()
                        .fill(phase >= 1 ? Color.accentColor : Color.primary.opacity(0.18))
                        .frame(width: 30, height: 17)
                        .overlay(alignment: phase >= 1 ? .trailing : .leading) {
                            Circle()
                                .fill(.white)
                                .frame(width: 13, height: 13)
                                .padding(2)
                        }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.accentColor.opacity(0.1)))
                .overlay(TargetPulseRing(color: phase >= 1 ? .green : .accentColor, cornerRadius: 9))
                .padding(.horizontal, 12)

                mockRow(name: "MonitorControl.app", active: true)
                Spacer()
            }

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 130, y: 92) : CGPoint(x: 274, y: 92),
                isClicking: phase >= 1
            )
        }
    }

    private func mockRow(name: String, active: Bool) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.primary.opacity(0.12))
                .frame(width: 18, height: 18)
            Text(name)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Spacer()
            Capsule()
                .fill(active ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.14))
                .frame(width: 24, height: 14)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 2)
    }
}

// MARK: - 5. Open at Login Stage

private struct OpenAtLoginStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack {
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Open at Login",
                            zhHans: "登录时打开",
                            zhHant: "在登入時打開",
                            ja: "ログイン時に開く",
                            ko: "로그인 시 열기",
                            de: "Bei der Anmeldung öffnen",
                            fr: "Ouvrir avec la session",
                            es: "Abrir al iniciar sesión"
                        )
                    )
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)

                VStack(spacing: 6) {
                    HStack(spacing: 9) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 22, height: 22)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Text("\(appName).app")
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: phase >= 1 ? "checkmark.circle.fill" : "plus.circle")
                            .font(.system(size: 13))
                            .foregroundStyle(phase >= 1 ? Color.green : Color.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.accentColor.opacity(0.1)))
                    .overlay(TargetPulseRing(color: phase >= 1 ? .green : .accentColor, cornerRadius: 8))

                    HStack(spacing: 9) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 18, height: 18)
                        Text("Calendar.app")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                }
                .padding(.horizontal, 12)

                Spacer()

                HStack {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)))
                    Image(systemName: "minus")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(5)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 24, y: 162) : CGPoint(x: 150, y: 66),
                isClicking: true
            )
        }
    }
}

// MARK: - 6. Finder Extension Stage

private struct FinderExtensionStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let extensionName: String

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "puzzlepiece.extension.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Finder Extensions",
                            zhHans: "访达扩展",
                            zhHant: "Finder 延伸功能",
                            ja: "Finder 機能拡張",
                            ko: "Finder 확장 프로그램",
                            de: "Finder-Erweiterungen",
                            fr: "Extensions du Finder",
                            es: "Extensiones del Finder"
                        )
                    )
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                    Spacer()
                }

                VStack(spacing: 5) {
                    HStack(spacing: 8) {
                        Image(systemName: phase >= 1 ? "checkmark.square.fill" : "square")
                            .font(.system(size: 12))
                            .foregroundStyle(phase >= 1 ? Color.accentColor : Color.secondary)
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 18, height: 18)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        Text(extensionName)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.accentColor.opacity(0.1)))
                    .overlay(
                        Group {
                            if phase == 0 {
                                TargetPulseRing(color: .accentColor, cornerRadius: 7)
                            }
                        }
                    )

                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.square.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.secondary.opacity(0.6))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 18, height: 18)
                        Text("QuickLook Extension")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                }

                Spacer(minLength: 2)

                HStack {
                    Spacer()
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Done",
                            zhHans: "完成",
                            zhHant: "完成",
                            ja: "完了",
                            ko: "완료",
                            de: "Fertig",
                            fr: "Terminé",
                            es: "Aceptar"
                        )
                    )
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                    .overlay(
                        Group {
                            if phase >= 1 {
                                TargetPulseRing(color: .white, cornerRadius: 7)
                            }
                        }
                    )
                }
            }
            .padding(14)
            .frame(width: 288, height: 152)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 44, y: 74) : CGPoint(x: 262, y: 142),
                isClicking: true
            )
        }
    }
}

// MARK: - 7. Native Prompt / Denied Fallback Stage

private struct NativePromptStage: View {
    let phase: Int
    let deniedFallback: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    var body: some View {
        if deniedFallback {
            LegacyListStage(
                phase: phase,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel.isEmpty
                    ? GrantStrings.text(
                        locale: locale,
                        en: "Re-enable in Settings",
                        zhHans: "在设置中重新开启",
                        zhHant: "在設定中重新開啟",
                        ja: "設定で再度有効にする",
                        ko: "설정에서 다시 켜기",
                        de: "In Einstellungen aktivieren",
                        fr: "Réactiver dans Réglages",
                        es: "Reactivar en Ajustes"
                    )
                    : paneLabel,
                showsPlusButton: false
            )
        } else {
            ZStack {
                VStack(spacing: 8) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "\(appName) would like access",
                            zhHans: "“\(appName)”想要请求此权限",
                            zhHant: "「\(appName)」想要要求此權限",
                            ja: "\(appName) がアクセスを求めています",
                            ko: "\(appName)이(가) 접근 권한을 요청함",
                            de: "„\(appName)“ möchte Zugriff",
                            fr: "\(appName) souhaite accéder",
                            es: "\(appName) quiere acceso"
                        )
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Click Allow in the system alert to continue",
                            zhHans: "请在系统弹窗中点击「允许」继续",
                            zhHant: "請在系統提示中按一下「允許」",
                            ja: "ダイアログで「許可」をクリック",
                            ko: "알림에서 ‘허용’을 클릭하여 계속",
                            de: "Klicke im Hinweis auf „Erlauben“",
                            fr: "Cliquez sur « Autoriser » pour continuer",
                            es: "Pulsa «Permitir» en el aviso"
                        )
                    )
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    HStack(spacing: 8) {
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Don’t Allow",
                                zhHans: "不允许",
                                zhHant: "不允許",
                                ja: "許可しない",
                                ko: "허용 안 함",
                                de: "Nicht erlauben",
                                fr: "Refuser",
                                es: "No permitir"
                            )
                        )
                        .font(.system(size: 9.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.1)))

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Allow",
                                zhHans: "允许",
                                zhHant: "允許",
                                ja: "許可",
                                ko: "허용",
                                de: "Erlauben",
                                fr: "Autoriser",
                                es: "Permitir"
                            )
                        )
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                        .overlay(
                            Group {
                                if phase >= 1 {
                                    TargetPulseRing(color: .white, cornerRadius: 7)
                                }
                            }
                        )
                    }
                    .padding(.top, 4)
                }
                .padding(14)
                .frame(width: 248)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                )

                MiniatureCursor(
                    position: phase == 0 ? CGPoint(x: 156, y: 80) : CGPoint(x: 214, y: 128),
                    isClicking: phase >= 1
                )
            }
        }
    }
}
