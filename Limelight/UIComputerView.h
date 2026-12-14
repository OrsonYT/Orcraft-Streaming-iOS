//
//  UIComputerView.h
//  Moonlight
//
//  Created by Diego Waxemberg on 10/22/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import <UIKit/UIKit.h>
#import "TemporaryHost.h"

@protocol HostCallback <NSObject>

- (void) hostClicked:(TemporaryHost*)host view:(UIView*)view;
- (void) hostLongClicked:(TemporaryHost*)host view:(UIView*)view;
- (void) addHostClicked;

@end

#if !TARGET_OS_TV
@interface UIComputerView : UIButton <UIContextMenuInteractionDelegate>
#else
@interface UIComputerView : UIButton
#endif

- (id) initWithComputer:(TemporaryHost*)host andCallback:(id<HostCallback>)callback;
- (id) initForAddWithCallback:(id<HostCallback>)callback;

+ (NSString *)displayNameForHost:(TemporaryHost *)host;
+ (void)setCustomName:(nullable NSString *)name forHostUuid:(NSString *)uuid;
+ (NSString *)specsForHost:(TemporaryHost *)host;
+ (NSString *)wallpaperKeyForHostUuid:(NSString *)uuid;
+ (UIImage *)wallpaperImageForHostUuid:(NSString *)uuid;
+ (void)setPresetWallpaper:(NSString *)presetName forHostUuid:(NSString *)uuid;
+ (BOOL)saveCustomWallpaperImage:(UIImage *)image forHostUuid:(NSString *)uuid;
+ (void)clearCustomizationForHostUuid:(NSString *)uuid;
+ (BOOL)isDesktopAppName:(NSString *)name;
+ (BOOL)isAppPinned:(NSString *)appId forHostUuid:(NSString *)uuid;
+ (void)setAppPinned:(BOOL)pinned appId:(NSString *)appId forHostUuid:(NSString *)uuid;

@end
