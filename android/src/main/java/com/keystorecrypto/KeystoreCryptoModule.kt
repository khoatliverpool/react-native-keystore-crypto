package com.keystorecrypto

import android.app.Activity
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import com.facebook.react.bridge.*
import java.security.KeyPairGenerator
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.spec.OAEPParameterSpec
import javax.crypto.spec.PSource

class KeystoreCryptoModule(private val reactContext: ReactApplicationContext) :
  ReactContextBaseJavaModule(reactContext) {

  override fun getName() = "KeystoreCrypto"

  @ReactMethod
  fun generateKeyPair(alias: String, promise: Promise) {
    try {
      if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
        promise.reject("UNSUPPORTED", "Android < 6.0 không hỗ trợ AndroidKeyStore")
        return
      }
      val kpg = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_RSA, "AndroidKeyStore")
      val builder = KeyGenParameterSpec.Builder(
        alias,
        KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
      )
        .setKeySize(2048)
        .setDigests(KeyProperties.DIGEST_SHA256, KeyProperties.DIGEST_SHA512)
        .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_OAEP)
        .setUserAuthenticationRequired(true)

      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        builder.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
      }

      kpg.initialize(builder.build())
      kpg.generateKeyPair()
      promise.resolve(null)
    } catch (e: Exception) {
      promise.reject("GEN_KEY_ERR", e)
    }
  }

  private fun getPrivateKey(alias: String): java.security.PrivateKey {
    val ks = KeyStore.getInstance("AndroidKeyStore")
    ks.load(null)
    val entry = ks.getEntry(alias, null) as? KeyStore.PrivateKeyEntry
      ?: throw IllegalStateException("No private key for alias=$alias")
    return entry.privateKey
  }

  @ReactMethod
  fun getPublicKeyPem(alias: String, promise: Promise) {
    try {
      val ks = KeyStore.getInstance("AndroidKeyStore")
      ks.load(null)
      val cert = ks.getCertificate(alias) ?: throw IllegalStateException("No cert for alias=$alias")
      val spki = cert.publicKey.encoded
      val b64 = Base64.encodeToString(spki, Base64.NO_WRAP)
      val pem = "-----BEGIN PUBLIC KEY-----\n$b64\n-----END PUBLIC KEY-----"
      promise.resolve(pem)
    } catch (e: Exception) {
      promise.reject("PUBKEY_ERR", e)
    }
  }

  private fun newOaepCipherForDecrypt(privateKey: java.security.PrivateKey): Cipher {
    val cipher = Cipher.getInstance("RSA/ECB/OAEPWithSHA-256AndMGF1Padding")
    val oaep = OAEPParameterSpec(
      "SHA-256",
      "MGF1",
      java.security.spec.MGF1ParameterSpec.SHA1, // Android OAEP default MGF1 SHA-1
      PSource.PSpecified.DEFAULT
    )
    cipher.init(Cipher.DECRYPT_MODE, privateKey, oaep)
    return cipher
  }

  @ReactMethod
  fun decryptRsaOaep(alias: String, ciphertextB64: String, requireBiometric: Boolean, promise: Promise) {
    try {
      val privateKey = getPrivateKey(alias)
      val ct = Base64.decode(ciphertextB64, Base64.DEFAULT)

      val activity: Activity? = currentActivity
      if (requireBiometric) {
        if (activity == null) {
          promise.reject("NO_ACTIVITY", "No current activity for biometric prompt")
          return
        }
        activity.runOnUiThread {
          try {
            val cipher = newOaepCipherForDecrypt(privateKey)
            val executor = ContextCompat.getMainExecutor(activity)
            val callback = object : BiometricPrompt.AuthenticationCallback() {
              override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                try {
                  val c = result.cryptoObject?.cipher ?: cipher
                  val pt = c.doFinal(ct)
                  val outB64 = Base64.encodeToString(pt, Base64.NO_WRAP)
                  promise.resolve(outB64)
                } catch (e: Exception) {
                  promise.reject("DECRYPT_ERR", e)
                }
              }
              override fun onAuthenticationError(code: Int, errString: CharSequence) {
                promise.reject("AUTH_ERR", Exception("$code: $errString"))
              }
            }
            val prompt = BiometricPrompt(activity, executor, callback)
            val info = BiometricPrompt.PromptInfo.Builder()
              .setTitle("Xác thực để giải mã")
              .setSubtitle("Dùng vân tay/face để giải mã secret")
              .setNegativeButtonText("Huỷ")
              .build()
            prompt.authenticate(BiometricPrompt.CryptoObject(cipher))
          } catch (e: Exception) {
            promise.reject("PROMPT_ERR", e)
          }
        }
      } else {
        val cipher = newOaepCipherForDecrypt(privateKey)
        val pt = cipher.doFinal(ct)
        val outB64 = Base64.encodeToString(pt, Base64.NO_WRAP)
        promise.resolve(outB64)
      }
    } catch (e: Exception) {
      promise.reject("DECRYPT_ERR", e)
    }
  }
}
