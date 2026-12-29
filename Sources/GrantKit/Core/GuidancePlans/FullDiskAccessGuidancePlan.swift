import Foundation

extension PermissionRegistry {
    static func fullDiskAccessPlan(
        profile: OSProfile,
        locale: GrantLocale,
        appName: String
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: profile, locale: locale)
        let supportsDrag = profile != .macOS27_3Plus

        if profile == .macOS27_3Plus {
            return GuidancePlan(
                permission: .fullDiskAccess,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .privacy(anchor: "Privacy_AllFiles"),
                archetype: .fullDiskAccess(supportsDrag: false),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "fda-open-add",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Open Full Disk Access & click +",
                            zhHans: "进入「完全磁盘访问权限」并点「+」",
                            zhHant: "點進「完全取用磁碟」並按「+」",
                            ja: "フルディスクアクセスを開き「+」",
                            ko: "전체 디스크 접근 열고 ‘+’ 클릭",
                            de: "Festplattenvollzugriff öffnen & „+“",
                            fr: "Ouvrez Accès complet puis « + »",
                            es: "Abre Acceso total al disco y pulsa «+»"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Open Full Disk Access in Privacy & Security, click + at the bottom left, then select \(appName) and open.",
                            zhHans: "先在「隐私与安全」点进「完全磁盘访问权限」，再点击左下角「+」选中「\(appName)」并打开。",
                            zhHant: "先在「隱私權與安全性」點進「完全取用磁碟」，再按左下角「+」選取「\(appName)」並打開。",
                            ja: "「プライバシーとセキュリティ」でフルディスクアクセスを開き、左下の「+」から \(appName) を選んで開きます。",
                            ko: "‘개인정보 보호 및 보안’에서 전체 디스크 접근 권한을 연 뒤 왼쪽 아래 ‘+’에서 \(appName)을(를) 선택해 여세요.",
                            de: "Öffne „Festplattenvollzugriff“ unter Datenschutz & Sicherheit und füge „\(appName)“ unten links über „+“ hinzu.",
                            fr: "Ouvrez « Accès complet au disque » dans Confidentialité et sécurité, cliquez sur « + » et sélectionnez \(appName).",
                            es: "Abre «Acceso total al disco» en Privacidad y seguridad, pulsa «+» y selecciona \(appName)."
                        ),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "fda-bypass-confirm",
                        stepNumber: 2,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Allow Bypass & Turn On Full Disk Access",
                            zhHans: "先绕过保护，再点「打开完全磁盘访问」",
                            zhHant: "先略過防護，再按「開啟『完全取用磁碟』」",
                            ja: "保護を無視しフルディスクアクセスをオンに",
                            ko: "보호 우회 후 전체 디스크 접근 켜기",
                            de: "Schutz umgehen & Zugriff aktivieren",
                            fr: "Contourner puis activer l’accès complet",
                            es: "Eludir y activar acceso total al disco"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Click Bypass System Protections, confirm each item, then click Turn On Full Disk Access.",
                            zhHans: "先点「绕过系统保护」，逐项确认 3 条提示后，再点「打开完全磁盘访问」。",
                            zhHant: "先點「繞過系統防護」，逐項確認後再按「開啟「完全取用磁碟」」。",
                            ja: "「システム保護を無視」を押した後、3 項目を確認して「フルディスクアクセスをオンにする」を押します。",
                            ko: "‘시스템 보호 기능 우회’를 누른 뒤 항목을 확인하고 ‘전체 디스크 접근 켜기’를 누르세요.",
                            de: "Klicke „Schutzfunktionen des Systems umgehen“, bestätige alles und klicke „Festplattenvollzugriff aktivieren“.",
                            fr: "Cliquez sur « Contourner les protections système », confirmez puis cliquez sur « Activer l’accès complet au disque ».",
                            es: "Pulsa «Eludir protecciones del sistema», confirma y pulsa «Activar acceso total al disco»."
                        ),
                        stagePhase: 1
                    ),
                    GuidanceStep(
                        id: "fda-auth",
                        stepNumber: 3,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Authenticate & restart if prompted",
                            zhHans: "验证并按提示重启（如需要）",
                            zhHant: "驗證並依提示重新啟動（如需）",
                            ja: "認証し、必要に応じて再起動",
                            ko: "인증 및 필요 시 재시동",
                            de: "Bestätigen & ggf. neu starten",
                            fr: "Validez et redémarrez si demandé",
                            es: "Confirma y reinicia si se solicita"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Confirm with Touch ID or password; click Quit Now if macOS prompts to reopen.",
                            zhHans: "输入密码或按触控 ID；若提示重启，点击「现在退出」并重新打开。",
                            zhHant: "輸入密碼或使用 Touch ID；若提示重啟，點「立即結束」並重新打開。",
                            ja: "Touch ID やパスワードで確認し、表示されたら「今すぐ終了」して開き直します。",
                            ko: "Touch ID 또는 암호로 확인하고, 안내가 나오면 ‘지금 종료’ 후 다시 여세요.",
                            de: "Mit Touch ID/Passwort bestätigen und bei Hinweis auf „Jetzt beenden“ klicken.",
                            fr: "Validez avec Touch ID/mot de passe puis cliquez sur « Quitter maintenant » si demandé.",
                            es: "Confirma con Touch ID/contraseña y pulsa «Salir ahora» si se indica."
                        ),
                        stagePhase: 2
                    )
                ],
                supportsAppDrag: false,
                appDragPresentation: AppDragPresentation.none
            )
        }

        return GuidancePlan(
            permission: .fullDiskAccess,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: "Privacy_AllFiles"),
            archetype: .fullDiskAccess(supportsDrag: supportsDrag),
            reassuranceNote: nil,
            steps: [
                GuidanceStep(
                    id: "fda-add",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Drag \(appName) into the list",
                        zhHans: "把「\(appName)」直接拖进设置列表",
                        zhHant: "將「\(appName)」直接拖進設定列表",
                        ja: "\(appName) を一覧へドラッグ",
                        ko: "\(appName)을(를) 목록으로 끌어다 놓기",
                        de: "„\(appName)“ in die Liste ziehen",
                        fr: "Glissez \(appName) dans la liste",
                        es: "Arrastra \(appName) a la lista"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Drag the icon below into Full Disk Access, or click + to add it.",
                        zhHans: "按住下方图标直接拖入「完全磁盘访问权限」列表，或点「+」添加。",
                        zhHant: "按住下方圖示拖入「完全取用磁碟」列表，或按「+」加入。",
                        ja: "下のアイコンをフルディスクアクセスへドラッグするか、「+」で追加します。",
                        ko: "아래 아이콘을 전체 디스크 접근 권한으로 끌어오거나 ‘+’로 추가하세요.",
                        de: "Ziehe das Symbol unten in die Liste oder klicke auf „+“.",
                        fr: "Glissez l’icône ci-dessous dans la liste ou cliquez sur « + ».",
                        es: "Arrastra el icono a la lista o pulsa «+» para añadirlo."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "fda-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Enable the toggle for \(appName)",
                        zhHans: "开启「\(appName)」开关",
                        zhHant: "開啟「\(appName)」開關",
                        ja: "\(appName) のスイッチをオンにする",
                        ko: "\(appName) 스위치 켜기",
                        de: "Schalter für „\(appName)“ aktivieren",
                        fr: "Activez \(appName)",
                        es: "Activa el interruptor de \(appName)"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Flip the switch next to \(appName) to on.",
                        zhHans: "将右侧开关拨至开启状态。",
                        zhHant: "將右側開關切換為開啟。",
                        ja: "\(appName) の横のスイッチをオンにします。",
                        ko: "\(appName) 옆의 스위치를 켜짐으로 변경하세요.",
                        de: "Schalte den Schalter neben „\(appName)“ ein.",
                        fr: "Basculez l’interrupteur à côté de \(appName).",
                        es: "Activa el interruptor junto a \(appName)."
                    ),
                    stagePhase: 1
                ),
                GuidanceStep(
                    id: "fda-auth",
                    stepNumber: 3,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Authenticate & restart if prompted",
                        zhHans: "验证并按提示重启（如需要）",
                        zhHant: "驗證並依提示重新啟動（如需）",
                        ja: "認証し、必要に応じて再起動",
                        ko: "인증 및 필요 시 재시동",
                        de: "Bestätigen & ggf. neu starten",
                        fr: "Validez et redémarrez si demandé",
                        es: "Confirma y reinicia si se solicita"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Confirm with Touch ID or password; relaunch if macOS prompts.",
                        zhHans: "输入密码或按触控 ID；若提示「退出并重新打开」，点确认即可。",
                        zhHant: "輸入密碼或使用 Touch ID；若提示「結束並重新打開」，確認即可。",
                        ja: "Touch ID やパスワードで確認し、表示されたら再起動してください。",
                        ko: "Touch ID 또는 암호로 확인하고, 안내가 나오면 다시 여세요.",
                        de: "Mit Touch ID/Passwort bestätigen und ggf. neu starten.",
                        fr: "Validez avec Touch ID/mot de passe et rouvrez si demandé.",
                        es: "Confirma con Touch ID/contraseña y reinicia si se indica."
                    ),
                    stagePhase: 2
                )
            ],
            supportsAppDrag: supportsDrag,
            appDragPresentation: supportsDrag ? .expanded : AppDragPresentation.none
        )
    }
}
