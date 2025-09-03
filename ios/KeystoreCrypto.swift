import Foundation
import LocalAuthentication
import Security

@objc(KeystoreCrypto)
class KeystoreCrypto: NSObject {

  @objc
  func generateKeyPair(_ alias: String,
                       resolver resolve: RCTPromiseResolveBlock,
                       rejecter reject: RCTPromiseRejectBlock) {
    let tag = alias.data(using: .utf8)!

    let access = SecAccessControlCreateWithFlags(
      nil,
      kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
      .evaluatorAuthenticated, // requires auth (biometry/passcode)
      nil
    )!

    let attributes: [String: Any] = [
      kSecAttrKeyType as String:            kSecAttrKeyTypeRSA,
      kSecAttrKeySizeInBits as String:      2048,
      kSecAttrIsPermanent as String:        true,
      kSecAttrApplicationTag as String:     tag,
      kSecAttrAccessControl as String:      access
    ]

    var error: Unmanaged<CFError>?
    if let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error) {
      _ = SecKeyCopyPublicKey(privateKey)
      resolve(nil)
    } else {
      reject("GEN_KEY_ERR", "Failed to create RSA key", error?.takeRetainedValue())
    }
  }

  @objc
  func getPublicKeyPem(_ alias: String,
                       resolver resolve: RCTPromiseResolveBlock,
                       rejecter reject: RCTPromiseRejectBlock) {
    let tag = alias.data(using: .utf8)!
    let q: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
      kSecAttrApplicationTag as String: tag,
      kSecReturnRef as String: true
    ]
    var item: CFTypeRef?
    let st = SecItemCopyMatching(q as CFDictionary, &item)
    guard st == errSecSuccess, let priv = item as! SecKey? else {
      reject("NO_KEY", "Key not found", nil); return
    }
    guard let pub = SecKeyCopyPublicKey(priv) else {
      reject("NO_PUB", "No public key", nil); return
    }
    var err: Unmanaged<CFError>?
    guard let spki = SecKeyCopyExternalRepresentation(pub, &err) as Data? else {
      reject("EXPORT_ERR", "Export pub failed", err?.takeRetainedValue()); return
    }
    let b64 = spki.base64EncodedString(options: [.lineLength64Characters])
    let pem = "-----BEGIN PUBLIC KEY-----\n\(b64)\n-----END PUBLIC KEY-----"
    resolve(pem)
  }

  @objc
  func decryptRsaOaep(_ alias: String,
                      ciphertextB64: String,
                      requireBiometric: Bool,
                      resolver resolve: RCTPromiseResolveBlock,
                      rejecter reject: RCTPromiseRejectBlock) {

    let tag = alias.data(using: .utf8)!
    let q: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
      kSecAttrApplicationTag as String: tag,
      kSecReturnRef as String: true
    ]
    var item: CFTypeRef?
    let st = SecItemCopyMatching(q as CFDictionary, &item)
    guard st == errSecSuccess, let privateKey = item as! SecKey? else {
      reject("NO_KEY", "Key not found", nil); return
    }

    guard let ct = Data(base64Encoded: ciphertextB64) else {
      reject("BAD_INPUT", "ciphertextB64 invalid", nil); return
    }

    var context: LAContext? = nil
    if requireBiometric {
      let c = LAContext()
      c.localizedReason = "Authenticate to decrypt secret"
      context = c
    }

    let alg = SecKeyAlgorithm.rsaEncryptionOAEPSHA256
    guard SecKeyIsAlgorithmSupported(privateKey, .decrypt, alg) else {
      reject("ALG_UNSUPPORTED", "Algorithm not supported", nil); return
    }

    var err: Unmanaged<CFError>?
    if let clear = SecKeyCreateDecryptedData(privateKey, alg, ct as CFData, &err) as Data? {
      resolve(clear.base64EncodedString())
    } else {
      reject("DECRYPT_ERR", "Decrypt failed", err?.takeRetainedValue())
    }
  }
}
