//
//  WHBleDeviceInfo.h
//  WHBleSDK
//
//  设备信息封装类
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "WHBleDevice.h"

NS_ASSUME_NONNULL_BEGIN

@interface WHBleDeviceInfo : NSObject

/// 设备标识符
@property (nonatomic, copy, readonly) NSString *identifier;

/// 数据类型
@property (nonatomic, assign, readonly) WHNotifyDataType dataType;

/// 数据值
@property (nonatomic, strong, readonly) id data;

/// 初始化方法
/// @param identifier 设备标识符
/// @param dataType 数据类型
/// @param data 数据值
- (instancetype)initWithIdentifier:(NSString *)identifier
                          dataType:(WHNotifyDataType)dataType
                              data:(id)data;

@end

NS_ASSUME_NONNULL_END

