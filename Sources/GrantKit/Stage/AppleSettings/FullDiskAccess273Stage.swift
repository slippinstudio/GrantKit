import AppKit
import SwiftUI

/// macOS 27.3 Full Disk Access 3-phase window-driven miniature stage.
struct FullDiskAccess273Stage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    @State private var entrySubphase = 0
    @State private var unlockedRows = 0
    @State private var touchIDPulse = false

    var body: some View {
        Group {
            switch phase {
            case 0:
                ZStack {
                    if entrySubphase == 0 {
                        ApplePrivacyRootListStage(
                            permission: .fullDiskAccess,
                            osProfile: .macOS27_3Plus,
                            locale: locale
                        )
                        .transition(.opacity)
                    } else {
                        AppleSettingsSubpaneStage(
                            phase: 0,
                            supportsDrag: false,
                            locale: locale,
                            appIcon: appIcon,
                            appName: appName,
                            paneLabel: paneLabel,
                            icon: "internaldrive.fill",
                            badgeColor: .gray,
                            showsPlusButton: true,
                            controlStyle: .toggle,
                            activeTogglePhase: 1,
                            touchIDPhase: nil
                        )
                        .transition(.opacity)
                    }
                }
            case 1:
                bypassConfirmScene
            default:
                touchIDAndRelaunchScene
            }
        }
        .task(id: phase) {
            if phase == 0 {
                unlockedRows = 0
                touchIDPulse = false
                while !Task.isCancelled {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        entrySubphase = 0
                    }
                    try? await Task.sleep(for: .milliseconds(2200))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 0.28)) {
                        entrySubphase = 1
                    }
                    try? await Task.sleep(for: .milliseconds(2200))
                }
            } else if phase == 1 {
                entrySubphase = 0
                touchIDPulse = false
                while !Task.isCancelled {
                    unlockedRows = 0
                    for step in 1...3 {
                        try? await Task.sleep(for: .milliseconds(550))
                        guard !Task.isCancelled else { return }
                        withAnimation(.easeInOut(duration: 0.25)) {
                            unlockedRows = step
                        }
                    }
                    try? await Task.sleep(for: .milliseconds(1600))
                }
            } else {
                entrySubphase = 0
                unlockedRows = 0
                touchIDPulse = false
                await Task.yield()
                guard !Task.isCancelled else { return }
                touchIDPulse = true
            }
        }
    }

    private var bypassConfirmScene: some View {
        let allUnlocked = unlockedRows >= 3
        let cursorY: CGFloat = allUnlocked ? 148 : CGFloat(66 + unlockedRows * 24)
        let cursorX: CGFloat = allUnlocked ? 176 : 264

        return ZStack {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Confirm access for \(appName)",
                            zhHans: "确认「\(appName)」风险提示",
                            zhHant: "確認「\(appName)」風險提示",
                            ja: "\(appName) のリスク確認",
                            ko: "\(appName) 위험 안내 확인",
                            de: "Zugriff für „\(appName)“ prüfen",
                            fr: "Confirmer l’accès de \(appName)",
                            es: "Confirmar acceso de \(appName)"
                        )
                    )
                    .font(.system(size: 9.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    Spacer()
                }

                VStack(spacing: 4) {
                    riskRow(
                        index: 0,
                        en: "Access all data & files",
                        zhHans: "读取、更改和导出所有数据",
                        zhHant: "讀取、更改及匯出所有資料",
                        ja: "すべてのデータへのアクセス",
                        ko: "모든 데이터 접근",
                        de: "Zugriff auf alle Daten",
                        fr: "Accès à toutes les données",
                        es: "Acceso a todos los datos"
                    )
                    riskRow(
                        index: 1,
                        en: "Hidden & deleted photos",
                        zhHans: "隐藏和最近删除的照片",
                        zhHant: "隱藏與最近刪除的照片",
                        ja: "非表示と最近削除した写真",
                        ko: "가려진 사진 및 최근 삭제 항목",
                        de: "Ausgeblendete & gelöschte Fotos",
                        fr: "Photos masquées et supprimées",
                        es: "Fotos ocultas y eliminadas"
                    )
                    riskRow(
                        index: 2,
                        en: "Browsing history & sites",
                        zhHans: "浏览历史记录和登录网站",
                        zhHant: "瀏覽記錄與登入網站",
                        ja: "閲覧履歴とサイト操作",
                        ko: "방문 기록 및 웹사이트",
                        de: "Verlauf & angemeldete Websites",
                        fr: "Historique et sites connectés",
                        es: "Historial y sitios iniciados"
                    )
                }

                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Turn On Full Disk Access",
                        zhHans: "打开完全磁盘访问",
                        zhHant: "開啟「完全取用磁碟」",
                        ja: "フルディスクアクセスをオンにする",
                        ko: "전체 디스크 접근 켜기",
                        de: "Festplattenvollzugriff aktivieren",
                        fr: "Activer l’accès complet au disque",
                        es: "Activar acceso total al disco"
                    )
                )
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(allUnlocked ? .white : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(allUnlocked ? Color.red : Color.primary.opacity(0.08))
                )
                .overlay(
                    Group {
                        if allUnlocked {
                            TargetPulseRing(color: .white, cornerRadius: 7)
                        }
                    }
                )
            }
            .padding(11)
            .frame(width: 284)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
            )

            MiniatureCursor(position: CGPoint(x: cursorX, y: cursorY), isClicking: true)
        }
    }

    private func riskRow(
        index: Int,
        en: String,
        zhHans: String,
        zhHant: String,
        ja: String,
        ko: String,
        de: String,
        fr: String,
        es: String
    ) -> some View {
        let isUnlocked = unlockedRows > index
        let isCurrent = unlockedRows == index
        return HStack(spacing: 6) {
            Image(systemName: isUnlocked ? "lock.open.fill" : "lock.fill")
                .font(.system(size: 8.5))
                .foregroundStyle(isUnlocked ? Color.red : Color.orange)
            Text(
                GrantStrings.text(
                    locale: locale,
                    en: en,
                    zhHans: zhHans,
                    zhHant: zhHant,
                    ja: ja,
                    ko: ko,
                    de: de,
                    fr: fr,
                    es: es
                )
            )
            .font(.system(size: 8.5, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer()
            Image(systemName: isUnlocked ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 9))
                .foregroundStyle(isUnlocked ? Color.red : Color.secondary.opacity(0.5))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isCurrent ? Color.orange.opacity(0.10) : Color.primary.opacity(0.05))
        )
        .overlay(
            Group {
                if isCurrent {
                    TargetPulseRing(color: .orange, cornerRadius: 5)
                }
            }
        )
    }

    private var touchIDAndRelaunchScene: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.red.opacity(touchIDPulse ? 0.0 : 0.45), lineWidth: 2)
                    .frame(width: 50, height: 50)
                    .scaleEffect(touchIDPulse ? 1.45 : 0.85)
                    .animation(.easeOut(duration: 1.25).repeatForever(autoreverses: false), value: touchIDPulse)

                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 52, height: 52)

                Image(systemName: "touchid")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(.red)
            }

            Text(
                GrantStrings.text(
                    locale: locale,
                    en: "Use Touch ID or password",
                    zhHans: "输入密码或按触控 ID 完成授权",
                    zhHant: "使用 Touch ID 或密碼完成授權",
                    ja: "Touch ID またはパスワードで確認",
                    ko: "Touch ID 또는 암호로 확인",
                    de: "Touch ID oder Passwort verwenden",
                    fr: "Touch ID ou mot de passe requis",
                    es: "Usa Touch ID o contraseña"
                )
            )
            .font(.system(size: 10.5, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .padding(.horizontal, 12)

            Text(
                GrantStrings.text(
                    locale: locale,
                    en: "Click Quit Now if macOS prompts to reopen",
                    zhHans: "如提示重启，点击「现在退出」并重新打开",
                    zhHant: "若提示重啟，點「立即結束」並重新打開",
                    ja: "表示されたら「今すぐ終了」して開き直す",
                    ko: "안내가 나오면 ‘지금 종료’ 후 다시 여세요",
                    de: "Bei Hinweis „Jetzt beenden“ & neu öffnen",
                    fr: "Cliquez sur « Quitter maintenant » puis rouvrez",
                    es: "Pulsa «Salir ahora» y vuelve a abrir"
                )
            )
            .font(.system(size: 8.5))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 12)
        }
    }
}
