platform :ios, '26.0'

target 'Moxie' do
  use_frameworks! :linkage => :static
  pod 'GoogleMLKit/DigitalInkRecognition', '~> 8.0'
end

# 依存 Pod の一部が、この Xcode では受け付けない古い対応 OS を宣言している。
post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '26.0'
    end
  end
end
