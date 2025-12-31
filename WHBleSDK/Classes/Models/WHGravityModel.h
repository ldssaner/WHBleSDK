//
//  WHGravityModel.h
//  WHBleSDK
//
//  重力/加速度数据模型
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHGravityModel : NSObject

/// X轴加速度 (单位: g)
@property (nonatomic, assign) double x;

/// Y轴加速度 (单位: g)
@property (nonatomic, assign) double y;

/// Z轴加速度 (单位: g)
@property (nonatomic, assign) double z;

/// 紧急状态标志 (0: 正常, 1: 紧急)
@property (nonatomic, assign) int emergency;

/// 静止检测标志 (0: 未触发, 1: 触发)
@property (nonatomic, assign) int inactive;

/// 活动检测标志 (0: 未触发, 1: 触发)
@property (nonatomic, assign) int active;

@end

NS_ASSUME_NONNULL_END

