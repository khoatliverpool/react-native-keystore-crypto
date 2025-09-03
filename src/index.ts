import { NativeModules } from 'react-native';

type Native = {
  generateKeyPair(alias: string): Promise<void>;
  getPublicKeyPem(alias: string): Promise<string>;
  decryptRsaOaep(alias: string, ciphertextB64: string, requireBiometric?: boolean): Promise<string>;
};

const { KeystoreCrypto } = NativeModules;
if (!KeystoreCrypto) {
  throw new Error('KeystoreCrypto native module not linked');
}

export default KeystoreCrypto as Native;
