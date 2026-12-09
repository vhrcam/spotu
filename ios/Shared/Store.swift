import Foundation
import Security

enum Store {
    static let group = "group.tot.mgmt.spotu"

    static var folder: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) ?? FileManager.default.temporaryDirectory
    }

    static var token: String? {
        get {
            var query = keychainItem
            query[kSecReturnData as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne
            var out: AnyObject?
            guard SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
            return String(data: data, encoding: .utf8)
        }
        set {
            SecItemDelete(keychainItem as CFDictionary)
            guard let newValue else { return }
            var item = keychainItem
            item[kSecValueData as String] = Data(newValue.utf8)
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(item as CFDictionary, nil)
        }
    }

    private static var keychainItem: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "spotu",
         kSecAttrAccount as String: "session",
         kSecAttrAccessGroup as String: group]
    }

    static var snapshot: Snapshot? {
        get { try? JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: snapshotFile)) }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                try? data.write(to: snapshotFile, options: .atomic)
            } else {
                try? FileManager.default.removeItem(at: snapshotFile)
            }
        }
    }

    private static var snapshotFile: URL { folder.appending(path: "feed.json") }
}
