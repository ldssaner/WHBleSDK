Pod::Spec.new do |s|
  s.name             = 'WHBleSDK'
  s.version          = '1.0.0'
  s.summary          = '健康设备蓝牙 SDK - Amu 设备专用'
  s.description      = <<-DESC
WHBleSDK 是一个封装了 Amu 健康设备蓝牙连接、数据采集、ECG 信号处理的 iOS SDK。
主要功能包括：
- 蓝牙设备扫描、连接、断开
- ECG 数据实时采集和滤波处理
- 心率计算
- 设备信息读取和设置
- 支持心电模式和呼吸模式
                       DESC

  s.homepage         = 'https://github.com/yourcompany/WHBleSDK'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'Your Company' => 'dev@yourcompany.com' }
  s.source           = { :git => 'https://github.com/yourcompany/WHBleSDK.git', :tag => s.version.to_s }

  s.ios.deployment_target = '12.0'
  s.swift_version = '5.0'

  s.source_files = 'WHBleSDK/Classes/**/*'
  
  s.public_header_files = [
    'WHBleSDK/Classes/WHBleSDK.h',
    'WHBleSDK/Classes/Core/WHBleManager.h',
    'WHBleSDK/Classes/Core/WHBleDevice.h',
    'WHBleSDK/Classes/Core/WHBleDeviceInfo.h',
    'WHBleSDK/Classes/Models/WHGravityModel.h',
    'WHBleSDK/Classes/Models/WHEcgDataModel.h',
    'WHBleSDK/Classes/Utils/WHDataUtils.h',
    'WHBleSDK/Classes/Utils/WHCRC8Utils.h'
  ]
  
  s.frameworks = 'CoreBluetooth', 'Foundation'
  
  # 需要蓝牙权限
  s.pod_target_xcconfig = {
    'INFOPLIST_KEY_NSBluetoothAlwaysUsageDescription' => '需要蓝牙权限来连接健康监测设备',
    'INFOPLIST_KEY_NSBluetoothPeripheralUsageDescription' => '需要蓝牙权限来连接健康监测设备'
  }
end

