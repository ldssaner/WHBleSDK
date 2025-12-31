//
//  WHBleDeviceInfo.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHBleDeviceInfo.h"

@implementation WHBleDeviceInfo

- (instancetype)initWithIdentifier:(NSString *)identifier
                          dataType:(WHNotifyDataType)dataType
                              data:(id)data {
    self = [super init];
    if (self) {
        _identifier = [identifier copy];
        _dataType = dataType;
        _data = data;
    }
    return self;
}

@end

