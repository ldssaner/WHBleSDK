//
//  WHGravityModel.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHGravityModel.h"

@implementation WHGravityModel

- (NSString *)description {
    return [NSString stringWithFormat:@"<WHGravityModel: x=%.3f, y=%.3f, z=%.3f, emergency=%d, inactive=%d, active=%d>",
            self.x, self.y, self.z, self.emergency, self.inactive, self.active];
}

@end

