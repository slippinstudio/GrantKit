import Foundation

extension PermissionRegistry {
    static func accessibilityPlan(
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        scope: GrantProtectionScope
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.accessibilityPaneTitle(for: profile, locale: locale)

        if profile == .macOS27_3Plus {
            let scopeStepTitle: String
            let scopeStepDetail: String
            let warningStepTitle: String
            let warningStepDetail: String

            switch scope {
            case .overrideSystemProtection:
                scopeStepTitle = GrantStrings.text(
                    locale: locale,
                    en: "Click Override System Protections",
                    zhHans: "点左下角「覆盖系统保护」",
                    zhHant: "按左下角「覆蓋系統防護」",
                    ja: "左下の「システム保護を上書き」をクリック",
                    ko: "왼쪽 하단 ‘시스템 보호 기능 오버라이드’ 클릭",
                    de: "„Schutzfunktionen des Systems umgehen“ klicken",
                    fr: "Cliquez sur « Ignorer les protections système »",
                    es: "Pulsa «Anular protecciones del sistema»"
                )
                scopeStepDetail = GrantStrings.text(
                    locale: locale,
                    en: "Skip the blue Choose Apps button and pick the bottom-left button.",
                    zhHans: "不要点右侧蓝色「选取App」，选择左下角灰色按钮。",
                    zhHant: "不要按右側藍色「選擇App」，請選左下角按鈕。",
                    ja: "右の青いボタンではなく、左下のボタンを押します。",
                    ko: "오른쪽 파란 버튼 대신 왼쪽 하단 버튼을 선택하세요.",
                    de: "Nicht den blauen Button, sondern den unten links wählen.",
                    fr: "Ignorez le bouton bleu et cliquez sur celui en bas à gauche.",
                    es: "Omite el botón azul y pulsa el de abajo a la izquierda."
                )
                warningStepTitle = GrantStrings.text(
                    locale: locale,
                    en: "Click all 5 OKs, then Allow Override",
                    zhHans: "点完 5 个「好」并点红色允许按钮",
                    zhHant: "按完 5 個「好」並按紅色允許按鈕",
                    ja: "「OK」を5回押し、赤い許可ボタンを押す",
                    ko: "‘확인’ 5번 클릭 후 빨간 허용 버튼 클릭",
                    de: "5× „OK“, dann roten Erlauben-Button klicken",
                    fr: "Validez les 5 « OK », puis le bouton rouge",
                    es: "Pulsa los 5 «Aceptar» y luego el botón rojo"
                )
                warningStepDetail = GrantStrings.text(
                    locale: locale,
                    en: "Click OK on all 5 rows, then click the red Allow button.",
                    zhHans: "依次点完 5 行「好」，红锁全开后点左下角红色「允许系统与App保护覆盖」。",
                    zhHant: "依序按完 5 列「好」，紅鎖打開後按左下角「允許覆蓋系統與App防護」。",
                    ja: "5行の「OK」を押してから左下の赤いボタンをクリックします。",
                    ko: "5줄의 ‘확인’을 누른 뒤 빨간색 허용 버튼을 누르세요.",
                    de: "Klicke in allen 5 Zeilen auf „OK“ und dann auf den roten Button.",
                    fr: "Cliquez sur « OK » sur 5 lignes, puis sur le bouton rouge.",
                    es: "Pulsa «Aceptar» en las 5 filas y luego el botón rojo."
                )
            case .selectSpecificApps:
                scopeStepTitle = GrantStrings.text(
                    locale: locale,
                    en: "Click Choose Apps",
                    zhHans: "点右侧蓝色「选取App」",
                    zhHant: "按右側藍色「選擇App」",
                    ja: "右の青い「アプリを選択」をクリック",
                    ko: "오른쪽 파란 ‘앱 선택’ 클릭",
                    de: "Auf „Apps wählen“ klicken",
                    fr: "Cliquez sur « Choisir des apps »",
                    es: "Pulsa «Seleccionar apps»"
                )
                scopeStepDetail = GrantStrings.text(
                    locale: locale,
                    en: "Limit control to selected apps while keeping system protection on.",
                    zhHans: "只授予控制特定 App 的权限，保持其他系统保护开启。",
                    zhHant: "僅允許控制特定 App，保持其他系統防護開啟。",
                    ja: "特定のアプリのみに制限し、システム保護を維持します。",
                    ko: "선택한 앱만 제어하도록 제한하고 시스템 보호를 유지합니다.",
                    de: "Steuerung nur für ausgewählte Apps erlauben.",
                    fr: "Limitez le contrôle aux apps sélectionnées.",
                    es: "Limita el control a las apps seleccionadas."
                )
                warningStepTitle = GrantStrings.text(
                    locale: locale,
                    en: "Choose target apps and confirm",
                    zhHans: "勾选需要被控制的 App 并确认",
                    zhHant: "勾選要控制的 App 並確認",
                    ja: "対象のアプリを選択して確認",
                    ko: "대상 앱을 선택하고 확인",
                    de: "Ziel-Apps auswählen und bestätigen",
                    fr: "Choisissez les apps cibles et validez",
                    es: "Elige las apps de destino y confirma"
                )
                warningStepDetail = GrantStrings.text(
                    locale: locale,
                    en: "Pick the apps this tool needs to interact with and save.",
                    zhHans: "在弹出的列表中选中需要交互的 App，核对无误后存储。",
                    zhHant: "在列表中勾選需要互動的 App，確認後儲存。",
                    ja: "連携するアプリを選択して保存します。",
                    ko: "연동할 앱을 선택하고 저장하세요.",
                    de: "Wähle die gewünschten Apps aus und klicke auf „Sichern“.",
                    fr: "Sélectionnez les apps voulues puis enregistrez.",
                    es: "Selecciona las apps necesarias y guarda."
                )
            }

            return GuidancePlan(
                permission: .accessibility,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .privacy(anchor: "Privacy_Accessibility"),
                archetype: .protectionOverride273(scope: scope),
                reassuranceNote: GrantStrings.text(
                    locale: locale,
                    en: "Note: The red warnings in System Settings describe the maximum capability of this permission, not what \(appName) actually reads.",
                    zhHans: "提示：系统设置列出的照片/信息等红字警告是系统对该权限理论上限的统一说明，并不代表 \(appName) 正在读取这些数据。",
                    zhHant: "提示：系統設定顯示的紅色警告是系統對此權限上限的統一說明，不代表 \(appName) 會讀取這些資料。",
                    ja: "注：システム設定の赤い警告はこの権限の最大範囲を示すもので、\(appName) が実際に読み取るわけではありません。",
                    ko: "참고: 시스템 설정의 빨간 경고는 이 권한의 최대 범위 안내이며, \(appName)이(가) 해당 데이터를 읽는다는 뜻이 아닙니다.",
                    de: "Hinweis: Die roten Warnungen zeigen nur die maximale Reichweite dieser Berechtigung, nicht was „\(appName)“ liest.",
                    fr: "Note : les avertissements rouges indiquent la portée maximale du droit, pas ce que lit \(appName).",
                    es: "Nota: los avisos rojos describen el alcance máximo del permiso, no lo que lee \(appName)."
                ),
                steps: [
                    GuidanceStep(
                        id: "273-add",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Click + and pick \(appName)",
                            zhHans: "点左下角「+」选择「\(appName)」",
                            zhHant: "按左下角「+」選擇「\(appName)」",
                            ja: "「+」をクリックし \(appName) を選択",
                            ko: "‘+’ 클릭 후 \(appName) 선택",
                            de: "Auf „+“ klicken und „\(appName)“ wählen",
                            fr: "Cliquez sur « + » et choisissez \(appName)",
                            es: "Pulsa «+» y elige \(appName)"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Select \(appName) under Recently Requested, or choose Choose App…",
                            zhHans: "在「最近请求」中直接点击「\(appName)」；如未出现，点「选取App…」。",
                            zhHant: "在「最近要求」中點選「\(appName)」；若未出現，按「選擇 App⋯」。",
                            ja: "「最近の要求」から \(appName) を選ぶか、「アプリを選択…」を押します。",
                            ko: "‘최근 요청’에서 \(appName)을(를) 선택하거나 ‘앱 선택…’을 누르세요.",
                            de: "Wähle „\(appName)“ unter „Zuletzt angefordert“ oder „App auswählen …“.",
                            fr: "Sélectionnez \(appName) dans « Demande récente » ou « Choisir une app… ».",
                            es: "Elige \(appName) en «Solicitudes recientes» o «Seleccionar app…»."
                        ),
                        stagePhase: 0,
                        highlightTag: "plus_menu"
                    ),
                    GuidanceStep(
                        id: "273-scope",
                        stepNumber: 2,
                        title: scopeStepTitle,
                        detail: scopeStepDetail,
                        stagePhase: 1,
                        highlightTag: scope == .overrideSystemProtection ? "override_btn" : "select_apps_btn"
                    ),
                    GuidanceStep(
                        id: "273-confirm-rows",
                        stepNumber: 3,
                        title: warningStepTitle,
                        detail: warningStepDetail,
                        stagePhase: 2,
                        highlightTag: "five_ok_allow"
                    ),
                    GuidanceStep(
                        id: "273-auth",
                        stepNumber: 4,
                        title: GrantStrings.text(
                            locale: locale,
                            en: "Verify with Touch ID or Password",
                            zhHans: "使用触控 ID 或密码确认",
                            zhHant: "使用 Touch ID 或密碼確認",
                            ja: "Touch ID またはパスワードで確認",
                            ko: "Touch ID 또는 암호로 확인",
                            de: "Mit Touch ID oder Passwort bestätigen",
                            fr: "Validez avec Touch ID ou mot de passe",
                            es: "Confirma con Touch ID o contraseña"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            en: "Once verified, this side guide automatically confirms and closes.",
                            zhHans: "验证完成后，此引导面板会自动显示成功并收起。",
                            zhHant: "驗證完成後，此引導面板會自動顯示成功並關閉。",
                            ja: "確認が完了すると、このガイドは自動で閉じます。",
                            ko: "확인이 완료되면 이 안내 패널이 자동으로 닫힙니다.",
                            de: "Danach bestätigt und schließt sich diese Anleitung automatisch.",
                            fr: "Une fois validé, ce guide se fermera automatiquement.",
                            es: "Una vez confirmado, esta guía se cerrará automáticamente."
                        ),
                        stagePhase: 3,
                        highlightTag: "touch_id"
                    )
                ],
                supportsAppDrag: false
            )
        }

        // macOS 13–26 and macOS 27.0–27.2 share the drag-or-toggle list workflow.
        return GuidancePlan(
            permission: .accessibility,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: "Privacy_Accessibility"),
            archetype: .legacyListAdd(supportsDrag: true),
            reassuranceNote: profile == .macOS27_0To27_2
                ? GrantStrings.text(
                    locale: locale,
                    en: "Note: In this version of macOS, Accessibility is named Device Control and Data Access.",
                    zhHans: "提示：在当前系统中，原「辅助功能」已更名为「设备控制和数据访问」。",
                    zhHant: "提示：在目前系統中，原「輔助使用」已更名為「裝置控制與資料取用」。",
                    ja: "注：現在のシステムでは「アクセシビリティ」が「デバイス制御とデータアクセス」に変更されています。",
                    ko: "참고: 현재 시스템에서는 ‘손쉬운 사용’이 ‘기기 제어 및 데이터 접근’으로 표시됩니다.",
                    de: "Hinweis: In diesem System heißt „Bedienungshilfen“ nun „Gerätesteuerung und Datenzugriff“.",
                    fr: "Note : dans ce système, « Accessibilité » s’appelle « Contrôle de l’appareil et accès aux données ».",
                    es: "Nota: en este sistema, «Accesibilidad» se llama «Control de dispositivos y acceso a datos»."
                )
                : nil,
            steps: [
                GuidanceStep(
                    id: "legacy-drag",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Drag or add \(appName)",
                        zhHans: "拖入或添加「\(appName)」",
                        zhHant: "拖入或加入「\(appName)」",
                        ja: "\(appName) をドラッグまたは追加",
                        ko: "\(appName) 끌어오기 또는 추가",
                        de: "„\(appName)“ ziehen oder hinzufügen",
                        fr: "Glissez ou ajoutez \(appName)",
                        es: "Arrastra o añade \(appName)"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Drag the app tile below into the list, or click + to browse.",
                        zhHans: "把下方图标拖进右侧系统设置列表，或点左下角「+」选取。",
                        zhHant: "將下方圖示拖進系統設定列表，或按左下角「+」選取。",
                        ja: "下のアイコンを一覧へドラッグするか、「+」で追加します。",
                        ko: "아래 아이콘을 목록으로 끌어오거나 ‘+’로 추가하세요.",
                        de: "Ziehe die App unten in die Liste oder klicke auf „+“.",
                        fr: "Glissez l’app ci-dessous dans la liste ou cliquez sur « + ».",
                        es: "Arrastra la app a la lista o pulsa «+» para buscarla."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "legacy-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Turn on the toggle",
                        zhHans: "开启右侧开关",
                        zhHant: "開啟右側開關",
                        ja: "右のスイッチをオンにする",
                        ko: "오른쪽 스위치 켜기",
                        de: "Schalter aktivieren",
                        fr: "Activez l’interrupteur",
                        es: "Activa el interruptor"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Make sure the switch next to \(appName) is enabled.",
                        zhHans: "确保「\(appName)」右侧的开关处于开启状态。",
                        zhHant: "確認「\(appName)」右側的開關已開啟。",
                        ja: "\(appName) の横のスイッチがオンか確認してください。",
                        ko: "\(appName) 옆의 스위치가 켜져 있는지 확인하세요.",
                        de: "Stelle sicher, dass der Schalter bei „\(appName)“ an ist.",
                        fr: "Vérifiez que l’interrupteur de \(appName) est activé.",
                        es: "Asegúrate de que el interruptor de \(appName) esté activado."
                    ),
                    stagePhase: 1
                ),
                GuidanceStep(
                    id: "legacy-auth",
                    stepNumber: 3,
                    title: GrantStrings.text(
                        locale: locale,
                        en: "Verify with Touch ID or Password",
                        zhHans: "按触控 ID 或输入密码",
                        zhHant: "使用 Touch ID 或密碼確認",
                        ja: "Touch ID またはパスワードで確認",
                        ko: "Touch ID 또는 암호로 확인",
                        de: "Mit Touch ID oder Passwort bestätigen",
                        fr: "Validez avec Touch ID ou mot de passe",
                        es: "Confirma con Touch ID o contraseña"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        en: "Access activates immediately once authenticated.",
                        zhHans: "确认后授权立即生效，面板将自动关闭。",
                        zhHant: "確認後權限立即生效，面板會自動關閉。",
                        ja: "認証後すぐに有効になり、パネルが閉じます。",
                        ko: "인증되면 즉시 적용되고 패널이 닫힙니다.",
                        de: "Nach der Bestätigung ist der Zugriff sofort aktiv.",
                        fr: "L’accès est actif immédiatement après validation.",
                        es: "El acceso se activa en cuanto confirmes."
                    ),
                    stagePhase: 2
                )
            ],
            supportsAppDrag: true
        )
    }
}
