//
//  WHEcgDataModel.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHEcgDataModel.h"

@implementation WHEcgDataModel

+ (instancetype)modelWithLeadI:(NSArray<NSNumber *> *)leadI
                        leadII:(NSArray<NSNumber *> *)leadII
                       leadIII:(NSArray<NSNumber *> *)leadIII
                       gravity:(WHGravityModel *)gravity
                      dataType:(WHEcgDataType)dataType {
    WHEcgDataModel *model = [[WHEcgDataModel alloc] init];
    model.leadI = leadI;
    model.leadII = leadII;
    model.leadIII = leadIII;
    model.gravity = gravity;
    model.dataType = dataType;
    model.timestamp = [NSDate date];
    model.sampleRate = 250;
    return model;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<WHEcgDataModel: leadI=%lu points, leadII=%lu points, leadIII=%lu points, dataType=%ld, filtered=%d>",
            (unsigned long)self.leadI.count,
            (unsigned long)self.leadII.count,
            (unsigned long)self.leadIII.count,
            (long)self.dataType,
            self.isFiltered];
}

@end

