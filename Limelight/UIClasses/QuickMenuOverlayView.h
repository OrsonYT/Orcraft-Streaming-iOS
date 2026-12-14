//
//  QuickMenuOverlayView.h
//  Moonlight
//
//  Copyright © 2026 Moonlight Game Streaming Project. All rights reserved.
//

#import <UIKit/UIKit.h>
#import "TemporarySettings.h"

NS_ASSUME_NONNULL_BEGIN

@protocol QuickMenuOverlayDelegate <NSObject>
- (void)quickMenuDidSelectTouchMode:(TouchMode)mode;
- (void)quickMenuDidRequestQuit;
- (void)quickMenuDidRequestRestart;
- (void)quickMenuDidRequestKeyboard;
- (void)quickMenuDidToggleVirtualController;
- (BOOL)quickMenuIsVirtualControllerVisible;
- (void)quickMenuDidChangeBitrate:(NSInteger)bitrateKbps;
- (void)quickMenuDidApplyLiveBitrate:(NSInteger)bitrateKbps;
- (void)quickMenuDidToggleWindowsTouchKeyboard:(BOOL)enabled;
- (void)quickMenuDidChangeWindowsDisplayScale:(NSInteger)scalePercent;
- (void)quickMenuSyncClipboardToHost;
- (void)quickMenuSyncClipboardFromHost;
@end

@interface QuickMenuOverlayView : UIView

@property (nonatomic, weak) id<QuickMenuOverlayDelegate> delegate;

- (instancetype)initWithSettings:(TemporarySettings *)settings delegate:(id<QuickMenuOverlayDelegate>)delegate;
- (void)showMenu;
- (void)hideMenu;
- (void)setPoorConnection:(BOOL)poor;
- (void)showRestartingOverlayWithSnapshot:(nullable UIView *)snapshot;
- (void)showConnectingOverlayWithText:(NSString *)text;
- (void)hideRestartingOverlay;

@end

NS_ASSUME_NONNULL_END
