Pod::Spec.new do |s|
  s.name             = 'apns_token'
  s.version          = '0.1.0'
  s.summary          = 'Jeton APNs brut pour MyFakt.'
  s.homepage         = 'https://www.myfakt.fr'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'MyFakt' => 'contact@myfakt.fr' }
  s.source           = { :path => '.' }
  s.source_files     = 'apns_token/Sources/apns_token/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
end
