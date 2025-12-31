//
//  WHNotchFilter.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHNotchFilter.h"
#import "WHButterworth.h"

@interface WHNotchFilter ()

@property (nonatomic, strong) WHButterworth *filter;

@end

@implementation WHNotchFilter

- (instancetype)initWithSampleRate:(int)sampleRate {
    self = [super init];
    if (self) {
        _filter = [[WHButterworth alloc] init];
        // 60Hz 陷波滤波器
        [_filter bandStopWithOrder:1 sampleRate:sampleRate centerFrequency:60 widthFrequency:5];
    }
    return self;
}

- (NSArray<NSNumber *> *)applyFilter:(NSArray<NSNumber *> *)inputSignal {
    NSMutableArray<NSNumber *> *outputSignal = [NSMutableArray arrayWithCapacity:inputSignal.count];
    
    for (NSNumber *input in inputSignal) {
        double filteredValue = [self.filter filter:input.doubleValue];
        [outputSignal addObject:@(filteredValue)];
    }
    
    return outputSignal;
}

- (void)reset {
    [self.filter reset];
}

@end

