//
//  WHBleManager.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHBleManager.h"
#import "WHBleDevice.h"
#import "WHBleDevice+Internal.h"

@interface WHBleManager () <CBCentralManagerDelegate>

@property (nonatomic, strong) CBCentralManager *centralManager;
@property (nonatomic, strong) NSMutableArray<WHBleDevice *> *mutableDevices;
@property (nonatomic, strong) NSMutableDictionary<NSString *, WHBleDevice *> *deviceDict;
@property (nonatomic, strong) NSTimer *scanTimer;
@property (nonatomic, assign) BOOL isActiveDisconnect;
@property (nonatomic, assign) WHBleDisconnectType disconnectType;
@property (nonatomic, copy) WHConnectionResultBlock pendingConnectionBlock;
@property (nonatomic, copy) NSString *pendingConnectIdentifier;

@end

@implementation WHBleManager

#pragma mark - Singleton

+ (instancetype)sharedManager {
    static dispatch_once_t onceToken;
    static WHBleManager *instance;
    dispatch_once(&onceToken, ^{
        instance = [[WHBleManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _centralManager = [[CBCentralManager alloc] initWithDelegate:self
                                                               queue:dispatch_get_main_queue()
                                                             options:@{CBCentralManagerOptionShowPowerAlertKey: @YES}];
        _mutableDevices = [NSMutableArray array];
        _deviceDict = [NSMutableDictionary dictionary];
        _isActiveDisconnect = NO;
        _disconnectType = WHBleDisconnectTypeNone;
    }
    return self;
}

#pragma mark - Properties

- (NSArray<WHBleDevice *> *)discoveredDevices {
    return [self.mutableDevices copy];
}

- (BOOL)isBluetoothAuthorized {
    if (@available(iOS 13.1, *)) {
        return self.centralManager.authorization == CBManagerAuthorizationAllowedAlways;
    }
    return YES;
}

- (WHBleState)bleState {
    switch (self.centralManager.state) {
        case CBManagerStateUnknown:
            return WHBleStateUnknown;
        case CBManagerStateResetting:
            return WHBleStateResetting;
        case CBManagerStateUnsupported:
            return WHBleStateUnsupported;
        case CBManagerStateUnauthorized:
            return WHBleStateUnauthorized;
        case CBManagerStatePoweredOff:
            return WHBleStatePoweredOff;
        case CBManagerStatePoweredOn:
            return WHBleStatePoweredOn;
        default:
            return WHBleStateUnknown;
    }
}

#pragma mark - Scan

- (void)startScanWithTimeout:(NSTimeInterval)timeout {
    if (self.centralManager.state != CBManagerStatePoweredOn) {
        NSLog(@"[WHBleSDK] 蓝牙未开启，无法扫描");
        return;
    }
    
    [self.mutableDevices removeAllObjects];
    [self.deviceDict removeAllObjects];
    _isScanning = YES;
    
    // 获取 Amu 设备的服务 UUID
    NSArray *serviceUUIDs = [self getAmuServiceUUIDs];
    [self.centralManager scanForPeripheralsWithServices:nil options:nil];
    
    NSLog(@"[WHBleSDK] 开始扫描设备");
    
    if (timeout > 0) {
        [self stopScanTimer];
        self.scanTimer = [NSTimer scheduledTimerWithTimeInterval:timeout
                                                          target:self
                                                        selector:@selector(scanTimeout)
                                                        userInfo:nil
                                                         repeats:NO];
    }
}

- (void)stopScan {
    if (self.centralManager) {
        [self.centralManager stopScan];
    }
    [self stopScanTimer];
    _isScanning = NO;
    NSLog(@"[WHBleSDK] 停止扫描");
}

- (void)stopScanTimer {
    if (self.scanTimer) {
        [self.scanTimer invalidate];
        self.scanTimer = nil;
    }
}

- (void)scanTimeout {
    [self stopScan];
    if ([self.delegate respondsToSelector:@selector(bleManagerDidScanTimeout:)]) {
        [self.delegate bleManagerDidScanTimeout:self];
    }
}

- (NSArray<CBUUID *> *)getAmuServiceUUIDs {
    return @[
        [CBUUID UUIDWithString:@"0001"],
        [CBUUID UUIDWithString:@"1800"],
        [CBUUID UUIDWithString:@"1801"],
        [CBUUID UUIDWithString:@"180A"],
        [CBUUID UUIDWithString:@"180F"],
        [CBUUID UUIDWithString:@"6e400001-b5a3-f393-e0a9-e50e24dcca9e"]
    ];
}

#pragma mark - Connect

- (void)connectWithIdentifier:(NSString *)identifier completion:(WHConnectionResultBlock)completion {
    WHBleDevice *device = self.deviceDict[identifier];
    if (device) {
        [self connectDevice:device completion:completion];
    } else {
        // 设备未发现，保存 identifier 等扫描发现后自动连接
        self.pendingConnectIdentifier = identifier;
        self.pendingConnectionBlock = completion;
        [self startScanWithTimeout:30];
    }
}

- (void)connectDevice:(WHBleDevice *)device completion:(WHConnectionResultBlock)completion {
    if (self.centralManager.state != CBManagerStatePoweredOn) {
        if (completion) {
            NSError *error = [NSError errorWithDomain:@"WHBleSDK"
                                                 code:-1
                                             userInfo:@{NSLocalizedDescriptionKey: @"蓝牙未开启"}];
            completion(nil, error);
        }
        return;
    }
    
    self.pendingConnectionBlock = completion;
    self.isActiveDisconnect = NO;
    
    CBPeripheral *peripheral = [device peripheral];
    if (peripheral) {
        [self.centralManager connectPeripheral:peripheral options:nil];
        NSLog(@"[WHBleSDK] 正在连接设备: %@", device.deviceName);
    }
}

- (void)disconnectWithType:(WHBleDisconnectType)type {
    if (self.connectedDevice) {
        [self disconnectDevice:self.connectedDevice type:type];
    }
}

- (void)disconnectDevice:(WHBleDevice *)device type:(WHBleDisconnectType)type {
    self.isActiveDisconnect = YES;
    self.disconnectType = type;
    
    CBPeripheral *peripheral = [device peripheral];
    if (peripheral) {
        [self.centralManager cancelPeripheralConnection:peripheral];
        NSLog(@"[WHBleSDK] 断开设备连接: %@", device.deviceName);
    }
}

#pragma mark - CBCentralManagerDelegate

- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
    WHBleState state = self.bleState;
    NSLog(@"[WHBleSDK] 蓝牙状态变化: %ld", (long)state);
    
    if ([self.delegate respondsToSelector:@selector(bleManager:didUpdateState:)]) {
        [self.delegate bleManager:self didUpdateState:state];
    }
    
    if (state == WHBleStatePoweredOn) {
        // 蓝牙开启，可以开始扫描
    } else if (state == WHBleStatePoweredOff) {
        // 蓝牙关闭，通知连接断开
        if (self.connectedDevice) {
            [self handleDisconnection:self.connectedDevice type:WHBleDisconnectTypeBluetoothOff error:nil];
        }
    }
}

- (void)centralManager:(CBCentralManager *)central
 didDiscoverPeripheral:(CBPeripheral *)peripheral
     advertisementData:(NSDictionary<NSString *, id> *)advertisementData
                  RSSI:(NSNumber *)RSSI {
    
    // 只处理 WH 开头的设备 (Amu 设备)
    if (![peripheral.name hasPrefix:@"WH"]) {
        return;
    }
    
    NSString *identifier = peripheral.identifier.UUIDString;
    
    // 检查是否已存在
    WHBleDevice *existingDevice = self.deviceDict[identifier];
    if (!existingDevice) {
        WHBleDevice *device = [[WHBleDevice alloc] initWithPeripheral:peripheral];
        self.deviceDict[identifier] = device;
        [self.mutableDevices addObject:device];
        
        NSLog(@"[WHBleSDK] 发现设备: %@, RSSI: %@", peripheral.name, RSSI);
        
        if ([self.delegate respondsToSelector:@selector(bleManager:didDiscoverDevice:RSSI:)]) {
            [self.delegate bleManager:self didDiscoverDevice:device RSSI:RSSI];
        }
    }
    
    // 通知设备列表更新
    if ([self.delegate respondsToSelector:@selector(bleManager:didUpdateDeviceList:)]) {
        [self.delegate bleManager:self didUpdateDeviceList:self.discoveredDevices];
    }
    
    if (self.onDeviceListUpdate) {
        self.onDeviceListUpdate(self.discoveredDevices);
    }
    
    // 检查是否有待连接的设备
    if (self.pendingConnectIdentifier && [identifier isEqualToString:self.pendingConnectIdentifier]) {
        WHBleDevice *device = self.deviceDict[identifier];
        [self stopScan];
        [self connectDevice:device completion:self.pendingConnectionBlock];
        self.pendingConnectIdentifier = nil;
    }
}

- (void)centralManager:(CBCentralManager *)central didConnectPeripheral:(CBPeripheral *)peripheral {
    [self stopScan];
    
    NSString *identifier = peripheral.identifier.UUIDString;
    WHBleDevice *device = self.deviceDict[identifier];
    
    if (device) {
        _connectedDevice = device;
        [device handleConnectionSuccess];
        
        NSLog(@"[WHBleSDK] 设备连接成功: %@", peripheral.name);
        
        if ([self.delegate respondsToSelector:@selector(bleManager:didConnectDevice:)]) {
            [self.delegate bleManager:self didConnectDevice:device];
        }
        
        if (self.pendingConnectionBlock) {
            self.pendingConnectionBlock(device, nil);
            self.pendingConnectionBlock = nil;
        }
        
        if (self.onConnectionResult) {
            self.onConnectionResult(device, nil);
        }
    }
}

- (void)centralManager:(CBCentralManager *)central didFailToConnectPeripheral:(CBPeripheral *)peripheral error:(NSError *)error {
    NSString *identifier = peripheral.identifier.UUIDString;
    WHBleDevice *device = self.deviceDict[identifier];
    
    NSLog(@"[WHBleSDK] 设备连接失败: %@, error: %@", peripheral.name, error);
    
    if ([self.delegate respondsToSelector:@selector(bleManager:didFailToConnectDevice:error:)]) {
        [self.delegate bleManager:self didFailToConnectDevice:device error:error];
    }
    
    if (self.pendingConnectionBlock) {
        self.pendingConnectionBlock(nil, error);
        self.pendingConnectionBlock = nil;
    }
    
    if (self.onConnectionResult) {
        self.onConnectionResult(nil, error);
    }
}

- (void)centralManager:(CBCentralManager *)central didDisconnectPeripheral:(CBPeripheral *)peripheral error:(NSError *)error {
    NSString *identifier = peripheral.identifier.UUIDString;
    WHBleDevice *device = self.deviceDict[identifier];
    
    WHBleDisconnectType type = self.isActiveDisconnect ? self.disconnectType : WHBleDisconnectTypeDeviceError;
    if (error && !self.isActiveDisconnect) {
        type = WHBleDisconnectTypeDeviceError;
    }
    
    [self handleDisconnection:device type:type error:error];
}

- (void)handleDisconnection:(WHBleDevice *)device type:(WHBleDisconnectType)type error:(NSError *)error {
    if (device) {
        [device handleDisconnection];
    }
    
    if (self.connectedDevice == device) {
        _connectedDevice = nil;
    }
    
    NSLog(@"[WHBleSDK] 设备断开连接: %@, type: %ld", device.deviceName, (long)type);
    
    if ([self.delegate respondsToSelector:@selector(bleManager:didDisconnectDevice:type:error:)]) {
        [self.delegate bleManager:self didDisconnectDevice:device type:type error:error];
    }
    
    if (self.onDisconnection) {
        self.onDisconnection(device, type, error);
    }
    
    self.isActiveDisconnect = NO;
    self.disconnectType = WHBleDisconnectTypeNone;
}

@end

