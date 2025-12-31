//
//  WHResample.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHResample.h"

@implementation WHResample

+ (NSArray<NSNumber *> *)signalWithSignal:(NSArray<NSNumber *> *)signal oldFs:(int)oldFs newFs:(int)newFs {
    if (signal.count == 0) {
        return @[];
    }
    
    if (oldFs == newFs) {
        return signal;
    }
    
    NSInteger oldLength = signal.count;
    NSInteger newLength = (NSInteger)ceil((double)oldLength * newFs / oldFs);
    
    NSMutableArray<NSNumber *> *result = [NSMutableArray arrayWithCapacity:newLength];
    
    double ratio = (double)(oldLength - 1) / (newLength - 1);
    
    for (NSInteger i = 0; i < newLength; i++) {
        double position = i * ratio;
        NSInteger index = (NSInteger)position;
        double fraction = position - index;
        
        if (index >= oldLength - 1) {
            [result addObject:signal[oldLength - 1]];
        } else {
            double value = signal[index].doubleValue * (1 - fraction) + signal[index + 1].doubleValue * fraction;
            [result addObject:@(value)];
        }
    }
    
    return result;
}

@end

