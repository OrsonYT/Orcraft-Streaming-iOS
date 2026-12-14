//
//  UIAppView.m
//  Moonlight
//
//  Created by Diego Waxemberg on 10/22/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import "UIAppView.h"
#import "UIComputerView.h"
#import "AppAssetManager.h"

static const float REFRESH_CYCLE = 1.0f;

@implementation UIAppView {
    TemporaryApp* _app;
    UILabel* _appLabel;
    UILabel* _badgeLabel;
    UILabel* _starLabel;
    CAGradientLayer* _gradientLayer;
    UIImageView* _appOverlay;
    UIImageView* _appImage;
    NSCache* _artCache;
    id<AppCallback> _callback;
}

static UIImage* noImage;

- (id) initWithApp:(TemporaryApp*)app cache:(NSCache*)cache andCallback:(id<AppCallback>)callback {
    self = [super init];
    _app = app;
    _callback = callback;
    _artCache = cache;

    if (noImage == nil) {
        noImage = [UIImage imageNamed:@"NoAppImage"];
    }

#if TARGET_OS_TV
    self.frame = CGRectMake(0, 0, 200, 265);
#else
    self.frame = CGRectMake(0, 0, 150, 200);
#endif

    self.backgroundColor = [UIColor colorWithRed:0.09 green:0.10 blue:0.13 alpha:1.0];
    [self setAlpha:app.hidden ? 0.4 : 1.0];

    _appImage = [[UIImageView alloc] initWithFrame:self.bounds];
    _appImage.contentMode = UIViewContentModeScaleAspectFill;
    _appImage.clipsToBounds = YES;
    [_appImage setImage:noImage];
    [self addSubview:_appImage];

    _gradientLayer = [CAGradientLayer layer];
    _gradientLayer.frame = self.bounds;
    _gradientLayer.colors = @[
        (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.05].CGColor,
        (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.35].CGColor,
        (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.92].CGColor
    ];
    _gradientLayer.locations = @[@0.0, @0.55, @1.0];
    [self.layer addSublayer:_gradientLayer];

#if !TARGET_OS_TV
    UIContextMenuInteraction* rightClickInteraction = [[UIContextMenuInteraction alloc] initWithDelegate:self];
    [self addInteraction:rightClickInteraction];
#else
    UILongPressGestureRecognizer* longPressRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(appLongClicked:)];
    [self addGestureRecognizer:longPressRecognizer];
#endif

    [self addTarget:self action:@selector(appClicked:) forControlEvents:UIControlEventPrimaryActionTriggered];
    [self addTarget:self action:@selector(buttonSelected:) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(buttonDeselected:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchCancel | UIControlEventTouchDragExit];

#if TARGET_OS_TV
    _appImage.adjustsImageWhenAncestorFocused = YES;
#else
    self.layer.shouldRasterize = YES;
    self.layer.rasterizationScale = [UIScreen mainScreen].scale;
    self.layer.cornerRadius = 14.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    self.focusEffect = [UIFocusHaloEffect effectWithRoundedRect:self.bounds
                                                  cornerRadius:self.layer.cornerRadius
                                                         curve:kCACornerCurveContinuous];
    [self registerForTraitChanges:@[[UITraitDisplayScale class]] withAction:@selector(updateRasterizationScale)];
    self.pointerInteractionEnabled = YES;
#endif

    [self updateAppImage];

    return self;
}

- (void)didMoveToSuperview {
    if (self.superview != nil) {
        [self updateLoop];
    }
}

#if !TARGET_OS_TV
- (void)updateRasterizationScale {
    CGFloat scale = (self.window.windowScene.screen ?: self.window.screen).scale;
    if (scale <= 0) {
        scale = self.traitCollection.displayScale;
    }
    if (scale > 0) {
        self.layer.rasterizationScale = scale;
    }
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window != nil) {
        [self updateRasterizationScale];
    }
}
#endif

- (void) appClicked:(UIView *)view {
    [_callback appClicked:_app view:view];
}

- (void) appLongClicked:(UILongPressGestureRecognizer*)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [_callback appLongClicked:_app view:self];
    }
}

#if !TARGET_OS_TV
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                        configurationForMenuAtLocation:(CGPoint)location {
    [self cancelTrackingWithEvent:nil];
    [_callback appLongClicked:_app view:self];
    return nil;
}
#endif

- (void) updateAppImage {
    [_appOverlay removeFromSuperview];
    _appOverlay = nil;
    [_appLabel removeFromSuperview];
    _appLabel = nil;
    [_badgeLabel removeFromSuperview];
    _badgeLabel = nil;
    [_starLabel removeFromSuperview];
    _starLabel = nil;

    BOOL isDesktop = [UIComputerView isDesktopAppName:_app.name];
    BOOL isRunning = [_app.id isEqualToString:_app.host.currentGame];
    BOOL isPinned = [UIComputerView isAppPinned:_app.id forHostUuid:_app.host.uuid];

    if (isDesktop) {
        [_appImage setImage:[UIComputerView wallpaperImageForHostUuid:_app.host.uuid]];
    } else {
        UIImage* appImage = [_artCache objectForKey:_app];
        if (appImage == nil) {
            appImage = [UIImage imageWithContentsOfFile:[AppAssetManager boxArtPathForApp:_app]];
            if (appImage != nil) {
                [_artCache setObject:appImage forKey:_app];
            }
        }
        if (appImage != nil &&
            !(appImage.size.width == 130.f && appImage.size.height == 180.f) &&
            !(appImage.size.width == 628.f && appImage.size.height == 888.f)) {
            [_appImage setImage:appImage];
        } else {
            [_appImage setImage:noImage];
        }
    }

#if !TARGET_OS_TV
    if (isRunning) {
        self.layer.borderWidth = 2.0;
        self.layer.borderColor = [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:1.0].CGColor;
    } else {
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    }
#endif

    if (isRunning) {
        _appOverlay = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"Play"]];
        _appOverlay.layer.shadowColor = [UIColor blackColor].CGColor;
        _appOverlay.layer.shadowOffset = CGSizeZero;
        _appOverlay.layer.shadowOpacity = 1.0;
        _appOverlay.layer.shadowRadius = 4.0;
        _appOverlay.contentMode = UIViewContentModeScaleAspectFit;
    }

    if (isRunning || isDesktop) {
        _badgeLabel = [[UILabel alloc] init];
        _badgeLabel.text = isRunning ? @"● En cours" : @"Bureau Windows";
        _badgeLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
        _badgeLabel.textColor = [UIColor whiteColor];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.backgroundColor = isRunning
            ? [UIColor colorWithRed:0.09 green:0.64 blue:0.29 alpha:0.92]
            : [UIColor colorWithRed:0.06 green:0.08 blue:0.12 alpha:0.72];
        _badgeLabel.layer.cornerRadius = 6.0;
        _badgeLabel.layer.masksToBounds = YES;
        [_badgeLabel sizeToFit];
        CGRect bf = _badgeLabel.frame;
        bf.size.width += 12.0;
        bf.size.height = 18.0;
        bf.origin = CGPointMake(8.0, 8.0);
        _badgeLabel.frame = bf;
    }

    if (isPinned) {
        _starLabel = [[UILabel alloc] initWithFrame:CGRectMake(self.bounds.size.width - 28.0, 8.0, 20.0, 20.0)];
        _starLabel.text = @"★";
        _starLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
        _starLabel.textColor = [UIColor colorWithRed:0.98 green:0.75 blue:0.14 alpha:1.0];
        _starLabel.textAlignment = NSTextAlignmentCenter;
        _starLabel.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.12 alpha:0.8];
        _starLabel.layer.cornerRadius = 10.0;
        _starLabel.layer.masksToBounds = YES;
    }

    _appLabel = [[UILabel alloc] init];
    _appLabel.textColor = [UIColor whiteColor];
    _appLabel.text = _app.name;
    _appLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
    _appLabel.textAlignment = NSTextAlignmentLeft;
    _appLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _appLabel.numberOfLines = 2;

    [self positionSubviews];

#if TARGET_OS_TV
    [_appImage.overlayContentView addSubview:_appLabel];
    [_appImage.overlayContentView addSubview:_appOverlay];
    if (_badgeLabel) [_appImage.overlayContentView addSubview:_badgeLabel];
    if (_starLabel) [_appImage.overlayContentView addSubview:_starLabel];
#else
    [self addSubview:_appLabel];
    if (_appOverlay) [self addSubview:_appOverlay];
    if (_badgeLabel) [self addSubview:_badgeLabel];
    if (_starLabel) [self addSubview:_starLabel];
#endif
}

- (void) buttonSelected:(id)sender {
    [UIView animateWithDuration:0.1 animations:^{
        self.transform = CGAffineTransformScale(self.transform, 0.97, 0.97);
        self->_appImage.layer.opacity = 0.65f;
    }];
}

- (void) buttonDeselected:(id)sender {
    [UIView animateWithDuration:0.12 animations:^{
        self->_appImage.layer.opacity = 1.0f;
    }];
}

- (void) positionSubviews {
    CGSize frameSize = _appImage.frame.size;
    CGFloat pad = 10.0;

    if (_appLabel != nil) {
        CGFloat labelH = 36.0;
        _appLabel.frame = CGRectMake(pad, frameSize.height - labelH - 8.0, frameSize.width - pad * 2.0, labelH);
    }

    if (_appOverlay != nil) {
        CGFloat iconSize = frameSize.width * 0.34;
        _appOverlay.frame = CGRectMake((frameSize.width - iconSize) / 2.0, (frameSize.height - iconSize) / 2.0 - 8.0, iconSize, iconSize);
    }
}

- (void) updateLoop {
    if (self.superview == nil) {
        return;
    }

    if ((_appOverlay != nil && ![_app.id isEqualToString:_app.host.currentGame]) ||
        (_appOverlay == nil && [_app.id isEqualToString:_app.host.currentGame])) {
        [self updateAppImage];
    }

#if !TARGET_OS_TV
    self.superview.layer.shadowOpacity = _app.hidden ? 0.0f : 0.45f;
#endif

    [self setAlpha:_app.hidden ? 0.4 : 1.0];
    [self performSelector:@selector(updateLoop) withObject:self afterDelay:REFRESH_CYCLE];
}

@end
