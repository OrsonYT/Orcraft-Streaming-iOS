//
//  TemporarySettings.h
//  Moonlight
//
//  Created by Cameron Gutman on 12/1/15.
//  Copyright © 2015 Moonlight Stream. All rights reserved.
//

#import "Settings+CoreDataClass.h"

typedef NS_ENUM(int32_t, ResolutionMode) {
    RESOLUTION_MODE_FIXED = 0,
    RESOLUTION_MODE_SAFE_AREA = 1,
    RESOLUTION_MODE_FULL = 2,
};

typedef NS_ENUM(int32_t, TouchMode) {
    TOUCH_MODE_TRACKPAD = 0,
    TOUCH_MODE_DIRECT_MOUSE = 1,
    TOUCH_MODE_NATIVE_TOUCH = 2,
};

@interface TemporarySettings : NSObject

@property (nonatomic, retain) Settings * parent;

@property (nonatomic, retain) NSNumber * bitrate;
@property (nonatomic, retain) NSNumber * framerate;
@property (nonatomic, retain) NSNumber * height;
@property (nonatomic, retain) NSNumber * width;
@property (nonatomic) ResolutionMode resolutionMode;
@property (nonatomic, retain) NSNumber * audioConfig;
@property (nonatomic, retain) NSNumber * onscreenControls;
@property (nonatomic, retain) NSString * uniqueId;
@property (nonatomic) enum {
    CODEC_PREF_AUTO,
    CODEC_PREF_H264,
    CODEC_PREF_HEVC,
    CODEC_PREF_AV1,
} preferredCodec;
@property (nonatomic) BOOL useFramePacing;
@property (nonatomic) BOOL multiController;
@property (nonatomic) BOOL swapABXYButtons;
@property (nonatomic) BOOL playAudioOnPC;
@property (nonatomic) BOOL optimizeGames;
@property (nonatomic) BOOL enableHdr;
@property (nonatomic) TouchMode touchMode;
@property (nonatomic) BOOL statsOverlay;
@property (nonatomic) enum {
    VIDEO_SCALING_FIT,
    VIDEO_SCALING_FILL,
    VIDEO_SCALING_STRETCH,
} videoScalingMode;

- (id) initFromSettings:(Settings*)settings;

@end
