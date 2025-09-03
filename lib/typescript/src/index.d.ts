declare module 'react-native-keystore-crypto' {
  export function generateKeyPair(alias: string): Promise<void>;
  export function getPublicKeyPem(alias: string): Promise<string>;
  export function decryptRsaOaep(alias: string, ciphertextB64: string, requireBiometric?: boolean): Promise<string>;
  const _default: {
    generateKeyPair: typeof generateKeyPair;
    getPublicKeyPem: typeof getPublicKeyPem;
    decryptRsaOaep: typeof decryptRsaOaep;
  };
  export default _default;
}
