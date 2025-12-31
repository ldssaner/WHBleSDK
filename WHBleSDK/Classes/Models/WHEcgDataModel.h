//
//  WHEcgDataModel.h
//  WHBleSDK
//
//  ECG 数据模型
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "WHGravityModel.h"
#import "WHBleDevice.h"

NS_ASSUME_NONNULL_BEGIN

@interface WHEcgDataModel : NSObject

/// Lead I 数据
@property (nonatomic, strong) NSArray<NSNumber *> *leadI;

/// Lead II 数据
@property (nonatomic, strong) NSArray<NSNumber *> *leadII;

/// Lead III 数据
@property (nonatomic, strong) NSArray<NSNumber *> *leadIII;

/// 重力数据
@property (nonatomic, strong, nullable) WHGravityModel *gravity;

/// 数据类型
@property (nonatomic, assign) WHEcgDataType dataType;

/// 是否为滤波后数据
@property (nonatomic, assign) BOOL isFiltered;

/// 采样率
@property (nonatomic, assign) int sampleRate;

/// 时间戳
@property (nonatomic, strong) NSDate *timestamp;

/// 便捷初始化
+ (instancetype)modelWithLeadI:(NSArray<NSNumber *> *)leadI
                        leadII:(NSArray<NSNumber *> *)leadII
                       leadIII:(NSArray<NSNumber *> *)leadIII
                       gravity:(nullable WHGravityModel *)gravity
                      dataType:(WHEcgDataType)dataType;

@end

NS_ASSUME_NONNULL_END

