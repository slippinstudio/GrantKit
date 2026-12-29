import AppKit
import SwiftUI

/// macOS 27.3 System & App Protection Override 4-phase miniature theater.
struct ProtectionOverride273Stage: View {
    let phase: Int
    let scope: GrantProtectionScope
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    @State private var unlockedRows: Int = 0
    @State private var touchIDPulse: Bool = false

    init(
        phase: Int,
        scope: GrantProtectionScope,
        locale: GrantLocale,
        appIcon: NSImage,
        appName: String
    ) {
        self.phase = phase
        self.scope = scope
        self.locale = locale
        self.appIcon = appIcon
        self.appName = appName
    }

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
                    Image(systemName: "shield.lefthalf.filled")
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
