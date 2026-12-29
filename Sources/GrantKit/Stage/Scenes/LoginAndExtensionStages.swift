import AppKit
import SwiftUI

// MARK: - Login Items & Background Services Stage

struct LoginItemStage: View {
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

// MARK: - Open at Login Stage

struct OpenAtLoginStage: View {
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

// MARK: - Finder Extension Stage

struct FinderExtensionStage: View {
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
