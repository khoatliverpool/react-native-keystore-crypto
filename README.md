# react-native-keystore-crypto (starter)

> RSA-OAEP-SHA256 decrypt using **Android Keystore** / **iOS Keychain** with optional **biometric prompt**.  
> Use this to provision a small secret (e.g., TOTP seed) sent by a server encrypted with the app's public key.

## Install (from Git)

```bash
yarn add git+https://github.com/yourname/react-native-keystore-crypto.git
# or
npm i git+https://github.com/yourname/react-native-keystore-crypto.git
```

For local dev, you can `yarn add ../react-native-keystore-crypto`.

### iOS
```bash
cd ios && pod install
```

## API

```ts
import KeystoreCrypto from 'react-native-keystore-crypto';

await KeystoreCrypto.generateKeyPair(alias: string): Promise<void>;
await KeystoreCrypto.getPublicKeyPem(alias: string): Promise<string>; // PEM SubjectPublicKeyInfo
await KeystoreCrypto.decryptRsaOaep(alias: string, ciphertextB64: string, requireBiometric?: boolean): Promise<string>; // plaintext base64
```

## Typical Flow

1. `generateKeyPair(alias)` once per device/user.  
2. `getPublicKeyPem(alias)` → send to server.  
3. Server encrypts secret using **RSA-OAEP-SHA256** with the given public key → returns `ciphertext_b64`.  
4. App calls `decryptRsaOaep(alias, ciphertext_b64, true)` → gets `secret_b64` → store with `react-native-keychain` (bind to biometrics).

## Usage Example

```ts
import KeystoreCrypto from 'react-native-keystore-crypto';
import * as Keychain from 'react-native-keychain';
import { Buffer } from 'buffer';

const KEY_ALIAS = 'otp_keypair_user123_deviceABC';

export async function provisionAndStoreSecret(ciphertextB64FromServer: string) {
  try { await KeystoreCrypto.generateKeyPair(KEY_ALIAS); } catch {}

  const secretB64 = await KeystoreCrypto.decryptRsaOaep(KEY_ALIAS, ciphertextB64FromServer, true);
  const secretUtf8 = Buffer.from(secretB64, 'base64').toString('utf8');

  await Keychain.setGenericPassword('k', secretB64, {
    service: 'otp_secret',
    accessible: Keychain.ACCESSIBLE.WHEN_UNLOCKED,
    accessControl: Keychain.ACCESS_CONTROL.BIOMETRY_CURRENT_SET,
  });

  return { secretUtf8, secretB64 };
}
```

## Notes

- Android uses `RSA/ECB/OAEPWithSHA-256AndMGF1Padding` (OAEP SHA-256).  
- iOS uses `SecKeyCreateDecryptedData(..., .rsaEncryptionOAEPSHA256, ...)`.  
- RSA plaintext size is limited (≈190 bytes for 2048-bit + OAEP SHA-256). Use envelope encryption for larger payloads.  
- iOS RSA decryption happens in **Keychain** (not Secure Enclave). To use Enclave, use EC keys (signing) rather than RSA decrypt.

## License
MIT
"# react-native-keystore-crypto" 
