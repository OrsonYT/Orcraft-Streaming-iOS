//
//  NativeTouchHandler.m
//  Moonlight
//
//  Copyright © 2026 Moonlight Game Streaming Project. All rights reserved.
//

#import "NativeTouchHandler.h"
#import "AbsoluteTouchHandler.h"

#include <Limelight.h>

@implementation NativeTouchHandler {
    StreamView* view;
    AbsoluteTouchHandler* fallbackHandler;
    NSMutableDictionary<NSValue*, NSNumber*>* activeTouchIds;
    NSMutableIndexSet* usedPointerIds;
}

- (id)initWithView:(StreamView*)view {
    self = [self init];
    self->view = view;
    self->fallbackHandler = [[AbsoluteTouchHandler alloc] initWithView:view];
    self->activeTouchIds = [[NSMutableDictionary alloc] init];
    self->usedPointerIds = [[NSMutableIndexSet alloc] init];
    return self;
}

- (BOOL)isNativeTouchSupported {
    return (LiGetHostFeatureFlags() & LI_FF_PEN_TOUCH_EVENTS) != 0;
}

- (uint32_t)allocatePointerIdForTouch:(UITouch*)touch {
    NSValue* key = [NSValue valueWithPointer:(__bridge const void *)touch];
    NSNumber* existing = activeTouchIds[key];
    if (existing != nil) {
        return [existing unsignedIntValue];
    }

    NSUInteger candidate = 0;
    while ([usedPointerIds containsIndex:candidate]) {
        candidate++;
    }

    [usedPointerIds addIndex:candidate];
    activeTouchIds[key] = @(candidate);
    return (uint32_t)candidate;
}

- (NSNumber*)pointerIdForTouch:(UITouch*)touch {
    NSValue* key = [NSValue valueWithPointer:(__bridge const void *)touch];
    return activeTouchIds[key];
}

- (void)releasePointerIdForTouch:(UITouch*)touch {
    NSValue* key = [NSValue valueWithPointer:(__bridge const void *)touch];
    NSNumber* existing = activeTouchIds[key];
    if (existing != nil) {
        [usedPointerIds removeIndex:[existing unsignedIntegerValue]];
        [activeTouchIds removeObjectForKey:key];
    }
}

- (BOOL)sendTouchEvent:(UITouch*)touch eventType:(uint8_t)eventType pointerId:(uint32_t)pointerId {
    CGSize videoSize = [view getVideoAreaSize];
    if (videoSize.width <= 0 || videoSize.height <= 0) {
        return YES;
    }

    CGPoint location = [view adjustCoordinatesForVideoArea:[touch locationInView:view]];
    float x = (float)(location.x / videoSize.width);
    float y = (float)(location.y / videoSize.height);

    float pressure = 0.0f;
    if (touch.maximumPossibleForce > 0.0f) {
        pressure = (float)(touch.force / touch.maximumPossibleForce);
        pressure = MIN(MAX(pressure, 0.0f), 1.0f);
    }

    float contactArea = 0.0f;
    if (touch.majorRadius > 0.0f) {
        float diameter = 2.0f * (float)touch.majorRadius;
        float normX = MIN(diameter, (float)videoSize.width) / (float)videoSize.width;
        float normY = MIN(diameter, (float)videoSize.height) / (float)videoSize.height;
        contactArea = sqrtf((normX * normX + normY * normY) * 0.5f);
    }

    return LiSendTouchEvent(eventType, pointerId, x, y, pressure,
                            contactArea, contactArea, LI_ROT_UNKNOWN) != LI_ERR_UNSUPPORTED;
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self isNativeTouchSupported]) {
        [fallbackHandler touchesBegan:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        uint32_t pointerId = [self allocatePointerIdForTouch:touch];
        if (![self sendTouchEvent:touch eventType:LI_TOUCH_EVENT_DOWN pointerId:pointerId]) {
            [self releasePointerIdForTouch:touch];
            [fallbackHandler touchesBegan:touches withEvent:event];
            return;
        }
    }
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self isNativeTouchSupported]) {
        [fallbackHandler touchesMoved:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        NSNumber* pointerId = [self pointerIdForTouch:touch];
        if (pointerId == nil) {
            continue;
        }

        [self sendTouchEvent:touch eventType:LI_TOUCH_EVENT_MOVE pointerId:[pointerId unsignedIntValue]];
    }
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self isNativeTouchSupported]) {
        [fallbackHandler touchesEnded:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        NSNumber* pointerId = [self pointerIdForTouch:touch];
        if (pointerId == nil) {
            continue;
        }

        [self sendTouchEvent:touch eventType:LI_TOUCH_EVENT_UP pointerId:[pointerId unsignedIntValue]];
        [self releasePointerIdForTouch:touch];
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event {
    if (![self isNativeTouchSupported]) {
        [fallbackHandler touchesCancelled:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        NSNumber* pointerId = [self pointerIdForTouch:touch];
        if (pointerId == nil) {
            continue;
        }

        [self sendTouchEvent:touch eventType:LI_TOUCH_EVENT_CANCEL pointerId:[pointerId unsignedIntValue]];
        [self releasePointerIdForTouch:touch];
    }
}

@end
