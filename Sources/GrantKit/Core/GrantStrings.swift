import Foundation

/// Centralized copy helpers matching exact macOS System Settings terminology.
public enum GrantStrings {
    public static func text(
        locale: GrantLocale,
        en: String,
        zhHans: String,
        zhHant: String,
        ja: String,
        ko: String,
        de: String,
        fr: String,
        es: String
    ) -> String {
        switch locale.resolvedLanguage {
        case .en: en
        case .zhHans: zhHans
        case .zhHant: zhHant
        case .ja: ja
        case .ko: ko
        case .de: de
        case .fr: fr
        case .es: es
        }
    }

    public static func accessibilityPaneTitle(for profile: OSProfile, locale: GrantLocale) -> String {
        switch profile {
        case .macOS13To26:
            return text(
                locale: locale,
                en: "Accessibility",
                zhHans: "辅助功能",
                zhHant: "輔助使用",
                ja: "アクセシビリティ",
                ko: "손쉬운 사용",
                de: "Bedienungshilfen",
                fr: "Accessibilité",
                es: "Accesibilidad"
            )
        case .macOS27_0To27_2:
            return text(
                locale: locale,
                en: "Device Control and Data Access",
                zhHans: "设备控制和数据访问",
                zhHant: "裝置控制與資料取用",
                ja: "デバイス制御とデータアクセス",
                ko: "기기 제어 및 데이터 접근",
                de: "Gerätesteuerung und Datenzugriff",
                fr: "Contrôle de l’appareil et accès aux données",
                es: "Control de dispositivos y acceso a datos"
            )
        case .macOS27_3Plus:
            return text(
                locale: locale,
                en: "System & App Protection Override",
                zhHans: "系统与App保护覆盖",
                zhHant: "覆蓋系統與App防護",
                ja: "システムとアプリの保護の上書き",
                ko: "시스템 및 앱 보호 기능 오버라이드",
                de: "Umgehen von Schutzfunktionen für System und Apps",
                fr: "Ignorer les protections du système et des apps",
                es: "Anulación de las protecciones del sistema y las apps"
            )
        }
    }

    public static func permissionDisplayName(
        for permission: PermissionKind,
        osProfile: OSProfile,
        locale: GrantLocale
    ) -> String {
        switch permission {
        case .accessibility:
            return accessibilityPaneTitle(for: osProfile, locale: locale)
        case .fullDiskAccess:
            return text(
                locale: locale,
                en: "Full Disk Access",
                zhHans: "完全磁盘访问权限",
                zhHant: "完全取用磁碟",
                ja: "フルディスクアクセス",
                ko: "전체 디스크 접근 권한",
                de: "Festplattenvollzugriff",
                fr: "Accès complet au disque",
                es: "Acceso total al disco"
            )
        case .inputMonitoring:
            return text(
                locale: locale,
                en: "Input Monitoring",
                zhHans: "输入监控",
                zhHant: "輸入監控",
                ja: "入力監視",
                ko: "입력 모니터링",
                de: "Eingabeüberwachung",
                fr: "Surveillance de l’entrée",
                es: "Monitorización de los dispositivos de entrada"
            )
        case .screenRecording:
            return text(
                locale: locale,
                en: "Screen & System Audio Recording",
                zhHans: "录屏与系统录音",
                zhHant: "螢幕與系統錄音",
                ja: "画面収録とシステムオーディオ録音",
                ko: "화면 및 시스템 오디오 녹음",
                de: "Aufnahme von Bildschirm & Systemaudio",
                fr: "Enregistrement de l’écran et des sons du système",
                es: "Grabación de pantalla y del audio del sistema"
            )
        case .appManagement:
            return text(
                locale: locale,
                en: "App Management",
                zhHans: "App管理",
                zhHant: "App管理",
                ja: "アプリ管理",
                ko: "앱 관리",
                de: "App-Verwaltung",
                fr: "Gestion des apps",
                es: "Gestión de las apps"
            )
        case .developerTools:
            return text(
                locale: locale,
                en: "Developer Tools",
                zhHans: "开发者工具",
                zhHant: "開發者工具",
                ja: "デベロッパツール",
                ko: "개발자 도구",
                de: "Entwickler-Werkzeuge",
                fr: "Outils de développement",
                es: "Herramientas para desarrolladores"
            )
        case .loginItem:
            return text(
                locale: locale,
                en: "Login Items",
                zhHans: "登录项",
                zhHant: "登入項目",
                ja: "ログイン項目",
                ko: "로그인 항목",
                de: "Anmeldeobjekte",
                fr: "Ouverture",
                es: "Ítems de inicio"
            )
        case .backgroundService(let displayName):
            return text(
                locale: locale,
                en: "Background Item (\(displayName))",
                zhHans: "后台项目（\(displayName)）",
                zhHant: "背景項目（\(displayName)）",
                ja: "バックグラウンド項目（\(displayName)）",
                ko: "백그라운드 항목(\(displayName))",
                de: "Hintergrundobjekt (\(displayName))",
                fr: "Élément en arrière-plan (\(displayName))",
                es: "Ítem en segundo plano (\(displayName))"
            )
        case .finderExtension(let displayName):
            return text(
                locale: locale,
                en: "Finder Extension (\(displayName))",
                zhHans: "访达扩展（\(displayName)）",
                zhHant: "Finder 延伸功能（\(displayName)）",
                ja: "Finder 機能拡張（\(displayName)）",
                ko: "Finder 확장 프로그램(\(displayName))",
                de: "Finder-Erweiterung (\(displayName))",
                fr: "Extension du Finder (\(displayName))",
                es: "Extensión del Finder (\(displayName))"
            )
        case .automation(_, let targetAppName):
            return text(
                locale: locale,
                en: "Automation (\(targetAppName))",
                zhHans: "自动化（\(targetAppName)）",
                zhHant: "自動化（\(targetAppName)）",
                ja: "オートメーション（\(targetAppName)）",
                ko: "자동화(\(targetAppName))",
                de: "Automation (\(targetAppName))",
                fr: "Automatisation (\(targetAppName))",
                es: "Automatización (\(targetAppName))"
            )
        case .notifications:
            return text(
                locale: locale,
                en: "Notifications",
                zhHans: "通知",
                zhHant: "通知",
                ja: "通知",
                ko: "알림",
                de: "Mitteilungen",
                fr: "Notifications",
                es: "Notificaciones"
            )
        case .camera:
            return text(
                locale: locale,
                en: "Camera",
                zhHans: "摄像头",
                zhHant: "相機",
                ja: "カメラ",
                ko: "카메라",
                de: "Kamera",
                fr: "Caméra",
                es: "Cámara"
            )
        case .microphone:
            return text(
                locale: locale,
                en: "Microphone",
                zhHans: "麦克风",
                zhHant: "麥克風",
                ja: "マイク",
                ko: "마이크",
                de: "Mikrofon",
                fr: "Micro",
                es: "Micrófono"
            )
        case .bluetooth:
            return text(
                locale: locale,
                en: "Bluetooth",
                zhHans: "蓝牙",
                zhHant: "藍牙",
                ja: "Bluetooth",
                ko: "Bluetooth",
                de: "Bluetooth",
                fr: "Bluetooth",
                es: "Bluetooth"
            )
        case .calendars:
            return text(
                locale: locale,
                en: "Calendars",
                zhHans: "日历",
                zhHant: "行事曆",
                ja: "カレンダー",
                ko: "캘린더",
                de: "Kalender",
                fr: "Calendriers",
                es: "Calendarios"
            )
        case .reminders:
            return text(
                locale: locale,
                en: "Reminders",
                zhHans: "提醒事项",
                zhHant: "提醒事項",
                ja: "リマインダー",
                ko: "미리 알림",
                de: "Erinnerungen",
                fr: "Rappels",
                es: "Recordatorios"
            )
        case .contacts:
            return text(
                locale: locale,
                en: "Contacts",
                zhHans: "联系人",
                zhHant: "聯絡人",
                ja: "連絡先",
                ko: "연락처",
                de: "Kontakte",
                fr: "Contacts",
                es: "Contactos"
            )
        case .custom(let descriptor):
            return descriptor.displayName(for: locale)
        }
    }
}
