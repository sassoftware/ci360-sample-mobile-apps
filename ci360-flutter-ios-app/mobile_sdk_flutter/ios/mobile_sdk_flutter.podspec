#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint mobile_sdk_flutter.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'mobile_sdk_flutter'
  s.version          = '0.0.1'
  s.summary          = 'A new Flutter plugin project.'
  s.description      = <<-DESC
A new Flutter plugin project.
                       DESC
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'sas.com' }
  s.source           = { :path => '.' }
  # Keep the canonical executor inside the published plugin archive. CocoaPods
  # development symlinks cannot safely traverse back to the repository-level
  # shared directory, and that directory does not exist for pub consumers.
  s.source_files = [
    'Classes/**/*.{h,m}',
    'SharedCI360Apple/**/*.{h,m}',
  ]
  s.public_header_files = 'Classes/**/*.h'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
    'HEADER_SEARCH_PATHS' => '"$(PODS_TARGET_SRCROOT)/SharedCI360Apple"',
  }
  s.preserve_paths = 'SASCollector.xcframework/**/*'
  s.xcconfig = {'OTHER_LDFLAGS' => '-framework SASCollector'}
  s.vendored_frameworks = 'SASCollector.xcframework'
end
