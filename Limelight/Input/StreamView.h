//
//  StreamView.h
//  Moonlight
//
//  Created by Cameron Gutman on 10/19/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import "ControllerSupport.h"
#import "OnScreenControls.h"
#import "StreamConfiguration.h"
#import "TemporarySettings.h"

@protocol UserInteractionDelegate <NSObject>

- (void) userInteractionBegan;
- (void) userInteractionEnded;

@end

#if TARGET_OS_TV
@interface StreamView : UIView <UITextFieldDelegate>
#else
@interface StreamView : UIView <UITextFieldDelegate, UIPointerInteractionDelegate>
#endif

- (void) setupStreamView:(ControllerSupport*)controllerSupport
     interactionDelegate:(id<UserInteractionDelegate>)interactionDelegate
                  config:(StreamConfiguration*)streamConfig;
- (void) showOnScreenControls;
- (OnScreenControlsLevel) getCurrentOscState;
- (CGSize) getVideoAreaSize;

#if !TARGET_OS_TV
- (CGPoint) adjustCoordinatesForVideoArea:(CGPoint)point;
- (void) updateCursorLocation:(CGPoint)location isMouse:(BOOL)isMouse;
- (void) setTouchMode:(TouchMode)mode;
- (void) toggleKeyboard;
- (void) toggleOnScreenControls;
#endif

@end
