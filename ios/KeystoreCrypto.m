#import <React/RCTBridgeModule.h>

@interface RCT_EXTERN_MODULE(KeystoreCrypto, NSObject)
RCT_EXTERN_METHOD(generateKeyPair:(NSString *)alias
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(getPublicKeyPem:(NSString *)alias
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(decryptRsaOaep:(NSString *)alias
                  ciphertextB64:(NSString *)ciphertextB64
                  requireBiometric:(BOOL)requireBiometric
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
@end
