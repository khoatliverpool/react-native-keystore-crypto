Pod::Spec.new do |s|
  s.name         = "react-native-keystore-crypto"
  s.version      = "0.1.0"
  s.summary      = "RSA OAEP decrypt via Keychain/Keystore for React Native"
  s.license      = { :type => "MIT" }
  s.author       = { "Your Name" => "you@example.com" }
  s.homepage     = "https://github.com/yourname/react-native-keystore-crypto"
  s.source       = { :git => "https://github.com/yourname/react-native-keystore-crypto.git", :tag => "#{s.version}" }
  s.platforms    = { :ios => "12.0" }
  s.source_files = "ios/*.{h,m,mm,swift}"
  s.requires_arc = true
  s.dependency 'React-Core'
end
