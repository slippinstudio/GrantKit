import Foundation

private struct LocalizedCopy {
    let en: String
    let zhHans: String
    let zhHant: String
    let ja: String
    let ko: String
    let de: String
    let fr: String
    let es: String

    func text(for locale: GrantLocale) -> String {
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
    }
}

extension PermissionRegistry {
    private static func loginItemsPaneTitle(locale: GrantLocale) -> String {
        GrantStrings.text(
            locale: locale,
            en: "Login Items & Extensions",
            zhHans: "登录项与扩展",
            zhHant: "登入項目與延伸功能",
            ja: "ログイン項目と機能拡張",
            ko: "로그인 항목 및 확장 프로그램",
            de: "Anmeldeobjekte & Erweiterungen",
            fr: "Ouverture et extensions",
            es: "Ítems de inicio y extensiones"
        )
    }

    static func builtInPlan(
        for permission: PermissionKind,
        context: GuidanceContext,
        hasStatusProbe: Bool
    ) -> GuidancePlan {
        let locale = context.locale
        let profile = context.osProfile
        let appName = context.appName

        switch permission {
        case .accessibility:
            return accessibilityPlan(profile: profile, locale: locale, appName: appName, scope: context.protectionScope)

        case .fullDiskAccess:
            return fullDiskAccessPlan(profile: profile, locale: locale, appName: appName)

        case .inputMonitoring:
            return promptThenSettingsPlan(
                permission: permission,
                anchor: "Privacy_ListenEvent",
                profile: profile,
                locale: locale,
                appName: appName,
                purpose: LocalizedCopy(
                    en: "Used to respond to global keyboard or mouse events.",
                    zhHans: "用于监听全局快捷键或鼠标事件。",
                    zhHant: "用於監聽全域快捷鍵或滑鼠事件。",
                    ja: "グローバルキーボードやマウスイベントに応答するために使用します。",
                    ko: "전역 키보드 또는 마우스 이벤트에 응답하는 데 사용됩니다.",
                    de: "Für globale Tastatur- oder Mausereignisse erforderlich.",
                    fr: "Utilisé pour les raccourcis clavier ou souris globaux.",
                    es: "Se usa para responder a eventos globales de teclado o ratón."
                )
            )

        case .screenRecording:
            return promptThenSettingsPlan(
                permission: permission,
                anchor: "Privacy_ScreenCapture",
                profile: profile,
                locale: locale,
                appName: appName,
                purpose: LocalizedCopy(
                    en: "Used to capture screen or window content.",
                    zhHans: "用于捕获屏幕内容或窗口信息。",
                    zhHant: "用於擷取螢幕內容或視窗資訊。",
                    ja: "画面やウィンドウの内容を取得するために使用します。",
                    ko: "화면 또는 창 내용을 캡처하는 데 사용됩니다.",
                    de: "Zum Erfassen von Bildschirm- oder Fensterinhalten erforderlich.",
                    fr: "Utilisé pour capturer l’écran ou les fenêtres.",
                    es: "Se usa para capturar el contenido de la pantalla o ventanas."
                )
            )

        case .appManagement:
            return standardListPlan(
                permission: permission,
                anchor: "Privacy_AppBundles",
                profile: profile,
                locale: locale,
                appName: appName,
                purpose: LocalizedCopy(
                    en: "Used to update or manage other application bundles.",
                    zhHans: "用于更新或管理其他应用包。",
                    zhHant: "用於更新或管理其他App套件。",
                    ja: "他のアプリを更新または管理するために使用します。",
                    ko: "다른 앱 번들을 업데이트하거나 관리하는 데 사용됩니다.",
                    de: "Zum Aktualisieren oder Verwalten anderer Apps erforderlich.",
                    fr: "Utilisé pour mettre à jour ou gérer d’autres apps.",
                    es: "Se usa para actualizar o gestionar otras apps."
                ),
                canAutoVerify: hasStatusProbe
            )

        case .developerTools:
            return standardListPlan(
                permission: permission,
                anchor: "Privacy_DevTools",
                profile: profile,
                locale: locale,
                appName: appName,
                purpose: LocalizedCopy(
                    en: "Used to run local developer debugging tools.",
                    zhHans: "用于运行本地开发调试工具。",
                    zhHant: "用於執行本機開發除錯工具。",
                    ja: "ローカルの開発・デバッグツールを実行するために使用します。",
                    ko: "로컬 개발 및 디버깅 도구를 실행하는 데 사용됩니다.",
                    de: "Zum Ausführen lokaler Entwickler-Werkzeuge erforderlich.",
                    fr: "Utilisé pour exécuter des outils de développement locaux.",
                    es: "Se usa para ejecutar herramientas de desarrollo locales."
                ),
                canAutoVerify: hasStatusProbe
            )

        case .loginItem:
            let paneTitle = loginItemsPaneTitle(locale: locale)
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .loginItems,
                archetype: .openAtLoginToggle,
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "\(permission.id)-locate",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Find \(appName) under Open at Login",
                            zhHans: "在「登录时打开」中找到「\(appName)」",
                            zhHant: "在「在登入時打開」中找到「\(appName)」",
                            ja: "「ログイン時に開く」で \(appName) を探す",
                            ko: "‘로그인 시 열기’에서 \(appName) 찾기",
                            de: "„\(appName)“ bei Anmeldung finden",
                            fr: "Trouvez \(appName) dans Ouverture",
                            es: "Busca \(appName) al iniciar sesión"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Locate \(appName) under Open at Login, or click + to add it.",
                            zhHans: "在「登录时打开」列表中找到「\(appName)」；如未出现，点左下角「+」添加。",
                            zhHant: "在「在登入時打開」列表中找到「\(appName)」；若未出現，按左下角「+」加入。",
                            ja: "一覧で \(appName) を探すか、左下の「+」で追加します。",
                            ko: "목록에서 \(appName)을(를) 찾거나 ‘+’ 버튼을 눌러 추가하세요.",
                            de: "Suche „\(appName)“ in der Liste oder klicke auf „+“.",
                            fr: "Localisez \(appName) dans la liste ou cliquez sur « + ».",
                            es: "Localiza \(appName) en la lista o haz clic en «+»."
                        ),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "\(permission.id)-confirm",
                        stepNumber: 2,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Confirm \(appName) is listed",
                            zhHans: "确认「\(appName)」已出现在列表中",
                            zhHant: "確認「\(appName)」已出現在列表中",
                            ja: "\(appName) が一覧にあることを確認",
                            ko: "목록에 \(appName)이(가) 있는지 확인",
                            de: "Prüfen, dass „\(appName)“ gelistet ist",
                            fr: "Vérifiez que \(appName) est listé",
                            es: "Confirma que \(appName) aparece en la lista"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Once listed under Open at Login, macOS launches it automatically at sign-in.",
                            zhHans: "添加到「登录时打开」后即生效，登录时会自动启动。",
                            zhHant: "加入「在登入時打開」後即生效，登入時會自動啟動。",
                            ja: "追加すると、ログイン時に自動で起動します。",
                            ko: "추가하면 로그인 시 자동으로 실행됩니다.",
                            de: "Einmal gelistet, startet macOS die App bei der Anmeldung.",
                            fr: "Une fois listée, l’app se lancera à l’ouverture de session.",
                            es: "Una vez añadida, se abrirá al iniciar sesión."
                        ),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: false,
                canAutoVerify: true
            )

        case .backgroundService(let serviceName):
            let sectionLabel = profile == .macOS27_3Plus
                ? GrantStrings.text(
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
                : GrantStrings.text(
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
            return loginItemPlan(
                permission: permission,
                profile: profile,
                locale: locale,
                appName: serviceName,
                itemDetail: LocalizedCopy(
                    en: "Enable \(serviceName) under \(sectionLabel).",
                    zhHans: "在「\(sectionLabel)」列表中开启「\(serviceName)」。",
                    zhHant: "在「\(sectionLabel)」列表中開啟「\(serviceName)」。",
                    ja: "「\(sectionLabel)」で「\(serviceName)」をオンにします。",
                    ko: "‘\(sectionLabel)’에서 ‘\(serviceName)’을(를) 켜세요.",
                    de: "Aktiviere „\(serviceName)“ unter „\(sectionLabel)“.",
                    fr: "Activez « \(serviceName) » sous « \(sectionLabel) ».",
                    es: "Activa «\(serviceName)» en «\(sectionLabel)»."
                ),
                canAutoVerify: hasStatusProbe
            )

        case .finderExtension(let extensionName):
            let paneTitle = loginItemsPaneTitle(locale: locale)
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .loginItems,
                archetype: .finderExtensionToggle(extensionName: extensionName),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "\(permission.id)-open",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Open Finder Extensions",
                            zhHans: "进入「访达扩展」列表",
                            zhHant: "打開「Finder 延伸功能」",
                            ja: "「Finder 機能拡張」を開く",
                            ko: "‘Finder 확장 프로그램’ 열기",
                            de: "„Finder-Erweiterungen“ öffnen",
                            fr: "Ouvrez « Extensions du Finder »",
                            es: "Abre «Extensiones del Finder»"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Scroll to Extensions and open the Finder Extensions panel.",
                            zhHans: "在「登录项与扩展」向下滑动，点开「访达扩展」右侧的信息按钮。",
                            zhHant: "向下捲動至「延伸功能」，打開「Finder 延伸功能」資訊面板。",
                            ja: "機能拡張までスクロールし、「Finder 機能拡張」を開きます。",
                            ko: "확장 프로그램으로 스크롤하여 ‘Finder 확장 프로그램’을 여세요.",
                            de: "Scrolle zu Erweiterungen und öffne die Finder-Erweiterungen.",
                            fr: "Faites défiler jusqu’à Extensions puis ouvrez Extensions du Finder.",
                            es: "Ve a Extensiones y abre Extensiones del Finder."
                        ),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "\(permission.id)-check",
                        stepNumber: 2,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Check \(extensionName) and click Done",
                            zhHans: "勾选「\(extensionName)」并点完成",
                            zhHant: "勾選「\(extensionName)」並按完成",
                            ja: "\(extensionName) を選んで「完了」をクリック",
                            ko: "\(extensionName) 선택 후 ‘완료’ 클릭",
                            de: "„\(extensionName)“ wählen und „Fertig“ klicken",
                            fr: "Cochez \(extensionName) puis « Terminé »",
                            es: "Marca \(extensionName) y haz clic en «Aceptar»"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Check the extension box and click Done to enable it in Finder.",
                            zhHans: "勾选对应的访达扩展复选框后点击「完成」即可生效。",
                            zhHant: "勾選對應的 Finder 延伸功能後按「完成」即可生效。",
                            ja: "チェックを入れて「完了」を押すと Finder で有効になります。",
                            ko: "체크박스를 선택한 후 ‘완료’를 누르면 적용됩니다.",
                            de: "Setze den Haken und klicke auf „Fertig“, um sie zu aktivieren.",
                            fr: "Cochez la case et cliquez sur « Terminé » pour l’activer.",
                            es: "Marca la casilla y pulsa «Aceptar» para activarla."
                        ),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: false,
                canAutoVerify: hasStatusProbe
            )

        case .automation(_, let targetAppName):
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Automation"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) control \(targetAppName).",
                    zhHans: "macOS 将询问是否允许「\(appName)」控制「\(targetAppName)」。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」控制「\(targetAppName)」。",
                    ja: "macOS は \(appName) に \(targetAppName) の制御を許可するか確認します。",
                    ko: "macOS에서 \(appName)의 \(targetAppName) 제어 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ „\(targetAppName)“ steuern darf.",
                    fr: "macOS demandera d’autoriser \(appName) à contrôler \(targetAppName).",
                    es: "macOS preguntará si permites que \(appName) controle \(targetAppName)."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .notifications:
            return nativePromptPlan(
                permission: permission,
                destination: .notifications,
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) send notifications.",
                    zhHans: "macOS 将询问是否允许「\(appName)」发送系统通知。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」傳送通知。",
                    ja: "macOS は \(appName) の通知送信を許可するか確認します。",
                    ko: "macOS에서 \(appName)의 알림 전송 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ Mitteilungen senden darf.",
                    fr: "macOS demandera d’autoriser \(appName) à envoyer des notifications.",
                    es: "macOS preguntará si permites que \(appName) envíe notificaciones."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .camera:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Camera"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) access the camera.",
                    zhHans: "macOS 将询问是否允许「\(appName)」访问摄像头。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」取用相機。",
                    ja: "macOS は \(appName) のカメラへのアクセスを許可するか確認します。",
                    ko: "macOS에서 \(appName)의 카메라 접근 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ auf die Kamera zugreifen darf.",
                    fr: "macOS demandera d’autoriser \(appName) à accéder à la caméra.",
                    es: "macOS preguntará si permites que \(appName) acceda a la cámara."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .microphone:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Microphone"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) access the microphone.",
                    zhHans: "macOS 将询问是否允许「\(appName)」访问麦克风。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」取用麥克風。",
                    ja: "macOS は \(appName) のマイクへのアクセスを許可するか確認します。",
                    ko: "macOS에서 \(appName)의 마이크 접근 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ auf das Mikrofon zugreifen darf.",
                    fr: "macOS demandera d’autoriser \(appName) à accéder au micro.",
                    es: "macOS preguntará si permites que \(appName) acceda al micrófono."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .bluetooth:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Bluetooth"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) use Bluetooth.",
                    zhHans: "macOS 将询问是否允许「\(appName)」使用蓝牙。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」使用藍牙。",
                    ja: "macOS は \(appName) の Bluetooth 使用を許可するか確認します。",
                    ko: "macOS에서 \(appName)의 Bluetooth 사용 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ Bluetooth verwenden darf.",
                    fr: "macOS demandera d’autoriser \(appName) à utiliser Bluetooth.",
                    es: "macOS preguntará si permites que \(appName) use Bluetooth."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .calendars:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Calendars"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) access Calendars.",
                    zhHans: "macOS 将询问是否允许「\(appName)」访问日历。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」取用行事曆。",
                    ja: "macOS は \(appName) のカレンダーへのアクセスを許可するか確認します。",
                    ko: "macOS에서 \(appName)의 캘린더 접근 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ auf Kalender zugreifen darf.",
                    fr: "macOS demandera d’autoriser \(appName) à accéder aux calendriers.",
                    es: "macOS preguntará si permites que \(appName) acceda a los calendarios."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .reminders:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Reminders"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) access Reminders.",
                    zhHans: "macOS 将询问是否允许「\(appName)」访问提醒事项。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」取用提醒事項。",
                    ja: "macOS は \(appName) のリマインダーへのアクセスを許可するか確認します。",
                    ko: "macOS에서 \(appName)의 미리 알림 접근 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ auf Erinnerungen zugreifen darf.",
                    fr: "macOS demandera d’autoriser \(appName) à accéder aux rappels.",
                    es: "macOS preguntará si permites que \(appName) acceda a los recordatorios."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .contacts:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Contacts"),
                profile: profile,
                locale: locale,
                appName: appName,
                promptSentence: LocalizedCopy(
                    en: "macOS will ask to let \(appName) access Contacts.",
                    zhHans: "macOS 将询问是否允许「\(appName)」访问联系人。",
                    zhHant: "macOS 將詢問是否允許「\(appName)」取用聯絡人。",
                    ja: "macOS は \(appName) の連絡先へのアクセスを許可するか確認します。",
                    ko: "macOS에서 \(appName)의 연락처 접근 허용 여부를 묻습니다.",
                    de: "macOS fragt, ob „\(appName)“ auf Kontakte zugreifen darf.",
                    fr: "macOS demandera d’autoriser \(appName) à accéder aux contacts.",
                    es: "macOS preguntará si permites que \(appName) acceda a los contactos."
                ),
                deniedFallback: context.isDeniedFallback
            )

        case .custom(let descriptor):
            let destination = descriptor.settingsURLString
                .flatMap(URL.init(string:))
                .map(SettingsDestination.url)
                ?? .privacyRoot
            let paneTitle = descriptor.displayName(for: locale)
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: destination,
                archetype: .legacyListAdd(supportsDrag: true),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "custom-open",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Open \(paneTitle)",
                            zhHans: "打开「\(paneTitle)」",
                            zhHant: "打開「\(paneTitle)」",
                            ja: "「\(paneTitle)」を開く",
                            ko: "‘\(paneTitle)’ 열기",
                            de: "„\(paneTitle)“ öffnen",
                            fr: "Ouvrez « \(paneTitle) »",
                            es: "Abre «\(paneTitle)»"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "System Settings will navigate to the target pane.",
                            zhHans: "系统设置将自动定位到对应页面。",
                            zhHant: "系統設定會自動前往對應頁面。",
                            ja: "システム設定が該当ページを開きます。",
                            ko: "시스템 설정이 해당 화면으로 이동합니다.",
                            de: "Die Systemeinstellungen öffnen den passenden Bereich.",
                            fr: "Les Réglages Système ouvrent la section cible.",
                            es: "Ajustes del Sistema abrirá la sección correspondiente."
                        ),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "custom-enable",
                        stepNumber: 2,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Add or enable \(appName)",
                            zhHans: "添加或开启「\(appName)」",
                            zhHant: "加入或開啟「\(appName)」",
                            ja: "\(appName) を追加または有効化",
                            ko: "\(appName) 추가 또는 켜기",
                            de: "„\(appName)“ hinzufügen oder aktivieren",
                            fr: "Ajoutez ou activez \(appName)",
                            es: "Añade o activa \(appName)"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Enable the toggle and confirm with password or Touch ID.",
                            zhHans: "开启开关后完成密码或触控 ID 验证。",
                            zhHant: "開啟開關後以密碼或 Touch ID 確認。",
                            ja: "スイッチをオンにし、パスワードまたは Touch ID で確認します。",
                            ko: "스위치를 켜고 암호 또는 Touch ID로 확인하세요.",
                            de: "Schalter aktivieren und per Passwort oder Touch ID bestätigen.",
                            fr: "Activez l’option puis validez par mot de passe ou Touch ID.",
                            es: "Activa el interruptor y confirma con contraseña o Touch ID."
                        ),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: true,
                canAutoVerify: hasStatusProbe
            )
        }
    }

    private static func promptThenSettingsPlan(
        permission: PermissionKind,
        anchor: String,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        purpose: LocalizedCopy
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: anchor),
            flowMode: .promptThenSettings,
            archetype: .promptThenSettings,
            reassuranceNote: purpose.text(for: locale),
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-alert",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Click Open System Settings",
                        zhHans: "在弹窗中点「打开系统设置」",
                        zhHant: "在提示框中按「打開系統設定」",
                        ja: "「“システム設定”を開く」をクリック",
                        ko: "‘시스템 설정 열기’ 클릭",
                        de: "„Systemeinstellungen öffnen“ klicken",
                        fr: "Cliquez sur « Ouvrir les Réglages Système »",
                        es: "Pulsa «Abrir Ajustes del Sistema»"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Skip the blue Deny button and click Open System Settings on the left.",
                        zhHans: "不要点右侧蓝色「拒绝」，点击左侧「打开系统设置」。",
                        zhHant: "不要按右側藍色「拒絕」，請按左側「打開系統設定」。",
                        ja: "右の「拒否」ではなく、左の「“システム設定”を開く」を押します。",
                        ko: "오른쪽 ‘거부’ 대신 왼쪽 ‘시스템 설정 열기’를 누르세요.",
                        de: "Klicke nicht auf „Verweigern“, sondern auf „Systemeinstellungen öffnen“.",
                        fr: "Ignorez « Refuser » et cliquez sur « Ouvrir les Réglages Système ».",
                        es: "Omite «Denegar» y pulsa «Abrir Ajustes del Sistema»."
                    ),
                    stagePhase: 0,
                    highlightTag: "open_settings_btn"
                ),
                GuidanceStep(
                    id: "\(permission.id)-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Turn on \(appName)",
                        zhHans: "开启「\(appName)」开关",
                        zhHant: "開啟「\(appName)」開關",
                        ja: "\(appName) をオンにする",
                        ko: "\(appName) 켜기",
                        de: "„\(appName)“ aktivieren",
                        fr: "Activez \(appName)",
                        es: "Activa \(appName)"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Turn on \(appName) in \(paneTitle); relaunch if macOS prompts.",
                        zhHans: "在「\(paneTitle)」中找到「\(appName)」并开启开关；如提示重启请确认。",
                        zhHant: "在「\(paneTitle)」中開啟「\(appName)」；若提示重新啟動請確認。",
                        ja: "「\(paneTitle)」で \(appName) をオンにします。必要なら再起動します。",
                        ko: "‘\(paneTitle)’에서 \(appName)을(를) 켜고, 안내 시 재시동하세요.",
                        de: "Aktiviere „\(appName)“ in „\(paneTitle)“ und starte ggf. neu.",
                        fr: "Activez \(appName) dans « \(paneTitle) » ; rouvrez si demandé.",
                        es: "Activa \(appName) en «\(paneTitle)» y reinicia si se solicita."
                    ),
                    stagePhase: 1,
                    highlightTag: "toggle"
                )
            ],
            supportsAppDrag: profile != .macOS27_3Plus,
            appDragPresentation: profile == .macOS27_3Plus ? AppDragPresentation.none : .collapsedFallback
        )
    }

    private static func standardListPlan(
        permission: PermissionKind,
        anchor: String,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        purpose: LocalizedCopy,
        canAutoVerify: Bool
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        let supportsDrag = profile != .macOS27_3Plus
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: anchor),
            archetype: .legacyListAdd(supportsDrag: supportsDrag),
            reassuranceNote: purpose.text(for: locale),
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-add",
                    stepNumber: 1,
                    title: supportsDrag
                        ? GrantStrings.text(
                            locale: locale,
                            en: "Drag \(appName) into the list",
                            zhHans: "把「\(appName)」直接拖进列表",
                            zhHant: "將「\(appName)」直接拖進列表",
                            ja: "\(appName) を一覧へドラッグ",
                            ko: "\(appName)을(를) 목록으로 끌어다 놓기",
                            de: "„\(appName)“ in die Liste ziehen",
                            fr: "Glissez \(appName) dans la liste",
                            es: "Arrastra \(appName) a la lista"
                        )
                        : GrantStrings.text(
                            locale: locale,
                            en: "Click + to add \(appName)",
                            zhHans: "点左下角「+」添加「\(appName)」",
                            zhHant: "按左下角「+」加入「\(appName)」",
                            ja: "「+」をクリックし \(appName) を追加",
                            ko: "‘+’ 클릭 후 \(appName) 추가",
                            de: "Auf „+“ klicken für „\(appName)“",
                            fr: "Cliquez sur « + » pour ajouter \(appName)",
                            es: "Pulsa «+» para añadir \(appName)"
                        ),
                    detail: supportsDrag
                        ? GrantStrings.text(
                            locale: locale,
                            en: "Drag the icon below into the list; if already present, skip to step 2.",
                            zhHans: "按住下方图标直接拖入左侧设置列表；如已在列表中，直接跳到第 2 步。",
                            zhHant: "按住下方圖示拖入列表；若已在列表中，直接跳至第 2 步。",
                            ja: "下のアイコンを一覧へドラッグします。すでにある場合は手順 2 へ。",
                            ko: "아래 아이콘을 목록으로 끌어오세요. 이미 있으면 2단계로 가세요.",
                            de: "Ziehe das Symbol in die Liste oder gehe direkt zu Schritt 2.",
                            fr: "Glissez l’icône dans la liste ou passez à l’étape 2.",
                            es: "Arrastra el icono a la lista o pasa al paso 2."
                        )
                        : GrantStrings.text(
                            locale: locale,
                            en: "Click + at the bottom left to add \(appName) to this list.",
                            zhHans: "请点击列表左下角「+」添加「\(appName)」。",
                            zhHant: "請按左下角「+」將「\(appName)」加入此列表。",
                            ja: "左下の「+」から \(appName) を追加します。",
                            ko: "왼쪽 아래 ‘+’ 버튼을 눌러 \(appName)을(를) 추가하세요.",
                            de: "Füge „\(appName)“ unten links über „+“ hinzu.",
                            fr: "Ajoutez \(appName) avec « + » en bas à gauche.",
                            es: "Añade \(appName) pulsando «+» abajo a la izquierda."
                        ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Enable the toggle & confirm",
                        zhHans: "开启开关并确认",
                        zhHant: "開啟開關並確認",
                        ja: "スイッチをオンにして確認",
                        ko: "스위치를 켜고 확인",
                        de: "Schalter aktivieren & bestätigen",
                        fr: "Activez l’option et confirmez",
                        es: "Activa el interruptor y confirma"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Flip the switch on and authenticate with Touch ID or password.",
                        zhHans: "打开开关并完成触控 ID 或密码验证。",
                        zhHant: "開啟開關並以 Touch ID 或密碼驗證。",
                        ja: "スイッチをオンにし、Touch ID やパスワードで認証します。",
                        ko: "스위치를 켜고 Touch ID 또는 암호로 인증하세요.",
                        de: "Schalter aktivieren und per Touch ID oder Passwort bestätigen.",
                        fr: "Activez puis validez par Touch ID ou mot de passe.",
                        es: "Actívalo y confirma con Touch ID o contraseña."
                    ),
                    stagePhase: 1
                )
            ],
            supportsAppDrag: supportsDrag,
            appDragPresentation: supportsDrag ? .expanded : AppDragPresentation.none,
            canAutoVerify: canAutoVerify
        )
    }

    private static func loginItemPlan(
        permission: PermissionKind,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        itemDetail: LocalizedCopy,
        canAutoVerify: Bool
    ) -> GuidancePlan {
        let paneTitle = loginItemsPaneTitle(locale: locale)
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .loginItems,
            archetype: .loginItemToggle,
            reassuranceNote: nil,
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-locate",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Locate \(appName) in the list",
                        zhHans: "在列表中找到「\(appName)」",
                        zhHant: "在列表中找到「\(appName)」",
                        ja: "一覧で \(appName) を探す",
                        ko: "목록에서 \(appName) 찾기",
                        de: "„\(appName)“ in der Liste finden",
                        fr: "Trouvez \(appName) dans la liste",
                        es: "Localiza \(appName) en la lista"
                    ),
                    detail: itemDetail.text(for: locale),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-switch",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Turn on the blue switch",
                        zhHans: "拨开右侧蓝色开关",
                        zhHant: "開啟右側藍色開關",
                        ja: "右のスイッチをオンにする",
                        ko: "오른쪽 파란 스위치 켜기",
                        de: "Blauen Schalter aktivieren",
                        fr: "Activez l’interrupteur bleu",
                        es: "Activa el interruptor azul"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Wait until the status turns green or shows active.",
                        zhHans: "等待下方状态变为绿点「正在后台运行」即表示成功。",
                        zhHant: "等待狀態變為綠點「正在背景執行」即表示成功。",
                        ja: "ステータスが緑色または実行中になるまで待ちます。",
                        ko: "상태가 초록색으로 바뀌면 완료입니다.",
                        de: "Warte, bis der Status grün bzw. aktiv angezeigt wird.",
                        fr: "Attendez que le statut devienne vert ou actif.",
                        es: "Espera a que el estado aparezca en verde o activo."
                    ),
                    stagePhase: 1
                )
            ],
            supportsAppDrag: false,
            canAutoVerify: canAutoVerify
        )
    }

    private static func nativePromptPlan(
        permission: PermissionKind,
        destination: SettingsDestination,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        promptSentence: LocalizedCopy,
        deniedFallback: Bool
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        let steps: [GuidanceStep]
        if deniedFallback {
            let usesCalendarMenu = permission == .calendars && GrantCalendarAccessUI.usesFullAccessMenu(osProfile: profile)
            let step1Title: String
            let step1Detail: String
            let step2Title: String
            let step2Detail: String

            if permission == .notifications {
                step1Title = GrantStrings.text(
                    locale: locale,
                    en: "Find \(appName) in Notifications",
                    zhHans: "在「通知」中找到「\(appName)」",
                    zhHant: "在「通知」中找到「\(appName)」",
                    ja: "「通知」で \(appName) を探す",
                    ko: "‘알림’에서 \(appName) 찾기",
                    de: "„\(appName)“ in Mitteilungen finden",
                    fr: "Trouvez \(appName) dans Notifications",
                    es: "Busca \(appName) en Notificaciones"
                )
                step1Detail = GrantStrings.text(
                    locale: locale,
                    en: "macOS won't re-prompt after denial; select \(appName) in Notifications settings.",
                    zhHans: "因为此前拒绝过弹窗，系统不会再次弹出；请在「通知」列表中点进「\(appName)」。",
                    zhHant: "因先前曾拒絕提示框，系統不會再詢問；請在「通知」中點進「\(appName)」。",
                    ja: "一度拒否すると再表示されないため、「通知」から \(appName) を開きます。",
                    ko: "이전에 거부되어 다시 묻지 않으므로 ‘알림’에서 \(appName)을(를) 여세요.",
                    de: "Nach einer Ablehnung fragt macOS nicht erneut – wähle „\(appName)“ in Mitteilungen.",
                    fr: "Après un refus, sélectionnez \(appName) dans les réglages Notifications.",
                    es: "Tras denegarlo, selecciona \(appName) en los ajustes de Notificaciones."
                )
                step2Title = GrantStrings.text(
                    locale: locale,
                    en: "Turn on Allow notifications",
                    zhHans: "开启「允许通知」开关",
                    zhHant: "開啟「允許通知」開關",
                    ja: "「通知を許可」をオンにする",
                    ko: "‘알림 허용’ 켜기",
                    de: "„Mitteilungen erlauben“ aktivieren",
                    fr: "Activez « Autoriser les notifications »",
                    es: "Activa «Permitir notificaciones»"
                )
                step2Detail = GrantStrings.text(
                    locale: locale,
                    en: "Enable Allow notifications and return to \(appName).",
                    zhHans: "打开「允许通知」开关后切回「\(appName)」即可接收通知。",
                    zhHant: "開啟「允許通知」後切回「\(appName)」即可接收通知。",
                    ja: "「通知を許可」をオンにして \(appName) に戻ります。",
                    ko: "‘알림 허용’을 켜고 \(appName)(으)로 돌아오면 됩니다.",
                    de: "Aktiviere „Mitteilungen erlauben“ und kehre zur App zurück.",
                    fr: "Activez « Autoriser les notifications » puis revenez dans l’app.",
                    es: "Activa «Permitir notificaciones» y vuelve a la app."
                )
            } else if case .automation(_, let targetAppName) = permission {
                step1Title = GrantStrings.text(
                    locale: locale,
                    en: "Find \(paneTitle) in Settings",
                    zhHans: "在系统设置中找到「\(paneTitle)」",
                    zhHant: "在系統設定中找到「\(paneTitle)」",
                    ja: "設定で「\(paneTitle)」を探す",
                    ko: "설정에서 ‘\(paneTitle)’ 찾기",
                    de: "„\(paneTitle)“ in Einstellungen finden",
                    fr: "Trouvez « \(paneTitle) » dans Réglages",
                    es: "Busca «\(paneTitle)» en Ajustes"
                )
                step1Detail = GrantStrings.text(
                    locale: locale,
                    en: "macOS won't re-prompt after denial, so enable it manually in System Settings.",
                    zhHans: "因为此前拒绝过弹窗，系统不会再次弹出，需手动在设置里开启。",
                    zhHant: "因先前曾拒絕提示框，系統不會再詢問，請手動於設定中開啟。",
                    ja: "一度拒否すると再表示されないため、システム設定で手動で有効にします。",
                    ko: "이전에 거부되어 다시 묻지 않으므로 시스템 설정에서 직접 켜세요.",
                    de: "Nach einer Ablehnung fragt macOS nicht erneut – aktiviere es manuell.",
                    fr: "Après un refus, macOS ne redemande plus : activez-le manuellement.",
                    es: "Tras denegarlo, macOS no volverá a preguntar; actívalo manualmente."
                )
                step2Title = GrantStrings.text(
                    locale: locale,
                    en: "Expand \(appName) and enable \(targetAppName)",
                    zhHans: "展开「\(appName)」并开启「\(targetAppName)」",
                    zhHant: "展開「\(appName)」並開啟「\(targetAppName)」",
                    ja: "\(appName) を展開し \(targetAppName) をオンに",
                    ko: "\(appName)을(를) 펼쳐 \(targetAppName) 켜기",
                    de: "„\(appName)“ aufklappen & „\(targetAppName)“ aktivieren",
                    fr: "Développez \(appName) et activez \(targetAppName)",
                    es: "Despliega \(appName) y activa \(targetAppName)"
                )
                step2Detail = GrantStrings.text(
                    locale: locale,
                    en: "Turn on the \(targetAppName) switch under \(appName) and return to the app.",
                    zhHans: "展开「\(appName)」后拨开「\(targetAppName)」开关，切回应用即可使用。",
                    zhHant: "展開「\(appName)」後開啟「\(targetAppName)」開關即可使用。",
                    ja: "\(appName) の下にある \(targetAppName) をオンにして戻ります。",
                    ko: "\(appName) 아래의 \(targetAppName) 스위치를 켜고 돌아오세요.",
                    de: "Aktiviere den Schalter für „\(targetAppName)“ unter „\(appName)“.",
                    fr: "Activez l’interrupteur de \(targetAppName) sous \(appName).",
                    es: "Activa el interruptor de \(targetAppName) bajo \(appName)."
                )
            } else {
                step1Title = GrantStrings.text(
                    locale: locale,
                    en: "Find \(paneTitle) in Settings",
                    zhHans: "在系统设置中找到「\(paneTitle)」",
                    zhHant: "在系統設定中找到「\(paneTitle)」",
                    ja: "設定で「\(paneTitle)」を探す",
                    ko: "설정에서 ‘\(paneTitle)’ 찾기",
                    de: "„\(paneTitle)“ in Einstellungen finden",
                    fr: "Trouvez « \(paneTitle) » dans Réglages",
                    es: "Busca «\(paneTitle)» en Ajustes"
                )
                step1Detail = GrantStrings.text(
                    locale: locale,
                    en: "macOS won't re-prompt after denial, so enable it manually in System Settings.",
                    zhHans: "因为此前拒绝过弹窗，系统不会再次弹出，需手动在设置里开启。",
                    zhHant: "因先前曾拒絕提示框，系統不會再詢問，請手動於設定中開啟。",
                    ja: "一度拒否すると再表示されないため、システム設定で手動で有効にします。",
                    ko: "이전에 거부되어 다시 묻지 않으므로 시스템 설정에서 직접 켜세요.",
                    de: "Nach einer Ablehnung fragt macOS nicht erneut – aktiviere es manuell.",
                    fr: "Après un refus, macOS ne redemande plus : activez-le manuellement.",
                    es: "Tras denegarlo, macOS no volverá a preguntar; actívalo manualmente."
                )
                if usesCalendarMenu {
                    step2Title = GrantStrings.text(
                        locale: locale,
                        en: "Set \(appName) to Full Access",
                        zhHans: "将「\(appName)」设为「完全访问」",
                        zhHant: "將「\(appName)」設為「完整取用權限」",
                        ja: "\(appName) を「フルアクセス」に設定",
                        ko: "\(appName)을(를) ‘전체 접근’으로 설정",
                        de: "Für „\(appName)“ „Voller Zugriff“ wählen",
                        fr: "Définissez « Accès complet » pour \(appName)",
                        es: "Selecciona «Acceso total» para \(appName)"
                    )
                    step2Detail = GrantStrings.text(
                        locale: locale,
                        en: "Choose Full Access from the menu; relaunch the app if macOS prompts.",
                        zhHans: "在右侧菜单选「完全访问」；如系统提示重启，点退出并重新打开即可。",
                        zhHant: "在右側選單選「完整取用權限」；若系統提示重啟，請結束並重新打開。",
                        ja: "「フルアクセス」を選びます。表示されたら再起動してください。",
                        ko: "‘전체 접근’을 선택하세요. 안내가 나오면 앱을 다시 여세요.",
                        de: "„Voller Zugriff“ wählen; bei Hinweis App neu starten.",
                        fr: "Choisissez « Accès complet » ; relancez l’app si demandé.",
                        es: "Elige «Acceso total»; reinicia la app si se solicita."
                    )
                } else {
                    step2Title = GrantStrings.text(
                        locale: locale,
                        en: "Turn on \(appName)",
                        zhHans: "开启「\(appName)」开关",
                        zhHant: "開啟「\(appName)」開關",
                        ja: "\(appName) をオンにする",
                        ko: "\(appName) 켜기",
                        de: "„\(appName)“ aktivieren",
                        fr: "Activez \(appName)",
                        es: "Activa \(appName)"
                    )
                    step2Detail = GrantStrings.text(
                        locale: locale,
                        en: "Flip the switch on; quit and reopen the app if macOS prompts.",
                        zhHans: "拨开开关；如系统提示重启，确认退出并重新打开即可生效。",
                        zhHant: "開啟開關；若系統提示重啟，確認結束並重新打開即可生效。",
                        ja: "スイッチをオンにし、表示されたら再起動してください。",
                        ko: "스위치를 켜고, 안내가 나오면 앱을 다시 여세요.",
                        de: "Schalter aktivieren; bei Hinweis App neu starten.",
                        fr: "Activez l’interrupteur ; relancez l’app si demandé.",
                        es: "Activa el interruptor; reinicia la app si se solicita."
                    )
                }
            }

            steps = [
                GuidanceStep(
                    id: "\(permission.id)-fallback-open",
                    stepNumber: 1,
                    title: step1Title,
                    detail: step1Detail,
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-fallback-toggle",
                    stepNumber: 2,
                    title: step2Title,
                    detail: step2Detail,
                    stagePhase: 1
                )
            ]
        } else {
            steps = [
                GuidanceStep(
                    id: "\(permission.id)-prompt-wait",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Watch for the system prompt",
                        zhHans: "留意系统弹出的授权框",
                        zhHant: "留意系統跳出的授權提示",
                        ja: "システムの確認ダイアログを確認",
                        ko: "시스템 권한 요청 알림 확인",
                        de: "Auf die Systemabfrage achten",
                        fr: "Attendez l’invite système",
                        es: "Espera el aviso del sistema"
                    ),
                    detail: promptSentence.text(for: locale),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-prompt-allow",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Click Allow",
                        zhHans: "点击「允许」",
                        zhHant: "按一下「允許」",
                        ja: "「許可」をクリック",
                        ko: "‘허용’ 클릭",
                        de: "Auf „Erlauben“ klicken",
                        fr: "Cliquez sur « Autoriser »",
                        es: "Pulsa «Permitir»"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "If denied by mistake, reopen this guide to jump straight to System Settings.",
                        zhHans: "若不小心点了拒绝，可重新打开本引导直达系统设置开启。",
                        zhHant: "若不小心按了拒絕，可重新開啟此引導直達系統設定。",
                        ja: "誤って拒否した場合は、このガイドを開き直すと設定へ移動できます。",
                        ko: "실수로 거부했다면 이 안내를 다시 열어 설정으로 바로 이동하세요.",
                        de: "Falls versehentlich verweigert, öffne diese Anleitung erneut.",
                        fr: "En cas de refus, rouvrez ce guide pour aller aux Réglages.",
                        es: "Si lo denegaste por error, reabre esta guía para ir a Ajustes."
                    ),
                    stagePhase: 1
                )
            ]
        }

        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: destination,
            flowMode: deniedFallback ? .directSettings : .nativePromptOnly,
            archetype: .nativePrompt(deniedFallback: deniedFallback),
            reassuranceNote: nil,
            steps: steps,
            supportsAppDrag: false
        )
    }
}
