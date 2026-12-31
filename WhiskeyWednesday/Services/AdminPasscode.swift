import Foundation
import Security

/// The passcode for the admin screens, kept in this device's Keychain.
/// The website checks it on every admin request.
enum AdminPasscode {
    private static var item: [String: Any] { [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.joeambrosino.WhiskeyWednesday.admin"
    ] }

    static var current: String? {
        var query = item
        query[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess,
              let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ passcode: String?) {
        SecItemDelete(item as CFDictionary)
        guard let passcode, !passcode.isEmpty else { return }
        var new = item
        new[kSecValueData as String] = Data(passcode.utf8)
        new[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(new as CFDictionary, nil)
    }
}
