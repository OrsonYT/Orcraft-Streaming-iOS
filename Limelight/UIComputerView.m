//
//  UIComputerView.m
//  Moonlight
//
//  Created by Diego Waxemberg on 10/22/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import "UIComputerView.h"

@implementation UIComputerView {
    TemporaryHost* _host;
    BOOL _isAddCard;
    UIView* _cardContainer;
    UIImageView* _hostIcon;
    CAGradientLayer* _gradientLayer;
    UILabel* _badgeLabel;
    UILabel* _hostLabel;
    UILabel* _specsLabel;
    UIView* _statusBar;
    UIImageView* _hostOverlay;
    UIActivityIndicatorView* _hostSpinner;
    id<HostCallback> _callback;
}

static const float REFRESH_CYCLE = 2.0f;

+ (NSString *)displayNameForHost:(TemporaryHost *)host {
    if (host == nil) return @"";
    if (host.uuid.length > 0) {
        NSString *custom = [[NSUserDefaults standardUserDefaults] stringForKey:[@"orcraft_pc_name_" stringByAppendingString:host.uuid]];
        if (custom.length > 0) {
            return custom;
        }
    }
    return host.name ?: @"";
}

+ (void)setCustomName:(nullable NSString *)name forHostUuid:(NSString *)uuid {
    if (uuid.length == 0) return;
    NSString *key = [@"orcraft_pc_name_" stringByAppendingString:uuid];
    NSString *trimmed = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length > 0) {
        [[NSUserDefaults standardUserDefaults] setObject:trimmed forKey:key];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
    }
}

+ (NSString *)specsForHost:(TemporaryHost *)host {
    if (host == nil) return @"";
    if (host.hardwareSpecs.length > 0) {
        return host.hardwareSpecs;
    }
    if (host.uuid.length > 0) {
        NSString *cached = [[NSUserDefaults standardUserDefaults] stringForKey:[@"orcraft_pc_specs_" stringByAppendingString:host.uuid]];
        if (cached.length > 0) {
            return cached;
        }
    }
    return @"";
}

+ (NSString *)wallpaperKeyForHostUuid:(NSString *)uuid {
    if (uuid.length > 0) {
        NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:[@"orcraft_pc_wp_" stringByAppendingString:uuid]];
        if (val.length > 0) {
            return val;
        }
    }
    return @"orcraft_wp_1";
}

+ (NSString *)customWallpaperFilePathForUuid:(NSString *)uuid {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *dir = [paths.firstObject stringByAppendingPathComponent:@"orcraft_wallpapers"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.jpg", uuid]];
}

+ (UIImage *)wallpaperImageForHostUuid:(NSString *)uuid {
    NSString *wp = [self wallpaperKeyForHostUuid:uuid];
    if ([wp hasPrefix:@"custom:"] && uuid.length > 0) {
        NSString *path = [self customWallpaperFilePathForUuid:uuid];
        UIImage *img = [UIImage imageWithContentsOfFile:path];
        if (img != nil) {
            return img;
        }
    }
    UIImage *preset = [UIImage imageNamed:wp];
    if (preset != nil) {
        return preset;
    }
    return [UIImage imageNamed:@"orcraft_wp_1"];
}

+ (void)setPresetWallpaper:(NSString *)presetName forHostUuid:(NSString *)uuid {
    if (uuid.length == 0 || presetName.length == 0) return;
    [[NSUserDefaults standardUserDefaults] setObject:presetName forKey:[@"orcraft_pc_wp_" stringByAppendingString:uuid]];
}

+ (BOOL)saveCustomWallpaperImage:(UIImage *)image forHostUuid:(NSString *)uuid {
    if (image == nil || uuid.length == 0) return NO;
    CGFloat maxDim = 960.0;
    CGSize size = image.size;
    UIImage *outputImage = image;
    if (size.width > maxDim || size.height > maxDim) {
        CGFloat scale = MIN(maxDim / size.width, maxDim / size.height);
        CGSize newSize = CGSizeMake(round(size.width * scale), round(size.height * scale));
        UIGraphicsBeginImageContextWithOptions(newSize, YES, 1.0);
        [image drawInRect:CGRectMake(0, 0, newSize.width, newSize.height)];
        outputImage = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    NSData *jpegData = UIImageJPEGRepresentation(outputImage, 0.85);
    if (jpegData == nil) return NO;
    NSString *path = [self customWallpaperFilePathForUuid:uuid];
    if (![jpegData writeToFile:path atomically:YES]) {
        return NO;
    }
    [[NSUserDefaults standardUserDefaults] setObject:[@"custom:" stringByAppendingString:uuid]
                                              forKey:[@"orcraft_pc_wp_" stringByAppendingString:uuid]];
    return YES;
}

+ (BOOL)isDesktopAppName:(NSString *)name {
    if (name.length == 0) return NO;
    NSString *lower = [[name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    return [lower isEqualToString:@"desktop"] ||
           [lower isEqualToString:@"bureau"] ||
           [lower isEqualToString:@"bureau windows"] ||
           [lower isEqualToString:@"mstsc.exe"];
}

+ (BOOL)isAppPinned:(NSString *)appId forHostUuid:(NSString *)uuid {
    if (appId.length == 0 || uuid.length == 0) return NO;
    NSArray<NSString *> *list = [[NSUserDefaults standardUserDefaults] stringArrayForKey:[@"orcraft_pinned_apps_" stringByAppendingString:uuid]];
    return [list containsObject:appId];
}

+ (void)setAppPinned:(BOOL)pinned appId:(NSString *)appId forHostUuid:(NSString *)uuid {
    if (appId.length == 0 || uuid.length == 0) return;
    NSString *key = [@"orcraft_pinned_apps_" stringByAppendingString:uuid];
    NSMutableArray<NSString *> *list = [NSMutableArray arrayWithArray:[[NSUserDefaults standardUserDefaults] stringArrayForKey:key] ?: @[]];
    if (pinned) {
        if (![list containsObject:appId]) {
            [list addObject:appId];
        }
    } else {
        [list removeObject:appId];
    }
    [[NSUserDefaults standardUserDefaults] setObject:list forKey:key];
}

+ (void)clearCustomizationForHostUuid:(NSString *)uuid {
    if (uuid.length == 0) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud removeObjectForKey:[@"orcraft_pc_name_" stringByAppendingString:uuid]];
    [ud removeObjectForKey:[@"orcraft_pc_specs_" stringByAppendingString:uuid]];
    [ud removeObjectForKey:[@"orcraft_pc_wp_" stringByAppendingString:uuid]];
    [ud removeObjectForKey:[@"orcraft_pinned_apps_" stringByAppendingString:uuid]];
    NSString *path = [self customWallpaperFilePathForUuid:uuid];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
}

- (CGSize)cardSizeForAdd:(BOOL)isAdd {
#if TARGET_OS_TV
    return isAdd ? CGSizeMake(320, 310) : CGSizeMake(500, 310);
#else
    if ([UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad) {
        return isAdd ? CGSizeMake(220, 228) : CGSizeMake(368, 228);
    } else {
        return isAdd ? CGSizeMake(176, 180) : CGSizeMake(290, 180);
    }
#endif
}

- (void)setupCardLayoutForAdd:(BOOL)isAdd {
    _isAddCard = isAdd;
    CGSize cardSize = [self cardSizeForAdd:isAdd];
    CGFloat barArea = isAdd ? 0.0 : 16.0;
    self.frame = CGRectMake(0, 0, cardSize.width, cardSize.height + barArea);
    self.bounds = CGRectMake(0, 0, cardSize.width, cardSize.height + barArea);

    self.layer.shadowColor = [[UIColor blackColor] CGColor];
    self.layer.shadowOffset = CGSizeMake(0, 8);
    self.layer.shadowRadius = 14.0;
    self.layer.shadowOpacity = 0.35;

    _cardContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cardSize.width, cardSize.height)];
    _cardContainer.backgroundColor = [UIColor colorWithRed:0.09 green:0.10 blue:0.13 alpha:1.0];
    _cardContainer.layer.cornerRadius = 16.0;
    _cardContainer.layer.masksToBounds = YES;
    _cardContainer.layer.borderWidth = 1.0;
    _cardContainer.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.14] CGColor];
    _cardContainer.userInteractionEnabled = NO;
    [self addSubview:_cardContainer];

    _hostIcon = [[UIImageView alloc] initWithFrame:_cardContainer.bounds];
    _hostIcon.contentMode = UIViewContentModeScaleAspectFill;
    _hostIcon.clipsToBounds = YES;
    _hostIcon.userInteractionEnabled = NO;
    [_cardContainer addSubview:_hostIcon];

    if (!isAdd) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.frame = _cardContainer.bounds;
        _gradientLayer.colors = @[
            (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.12].CGColor,
            (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.30].CGColor,
            (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.08 alpha:0.92].CGColor
        ];
        _gradientLayer.locations = @[@0.0, @0.50, @1.0];
        [_cardContainer.layer addSublayer:_gradientLayer];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 12, 110, 24)];
        _badgeLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        _badgeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        _badgeLabel.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.12 alpha:0.65];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.layer.cornerRadius = 8.0;
        _badgeLabel.layer.masksToBounds = YES;
        _badgeLabel.layer.borderWidth = 0.8;
        _badgeLabel.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.18] CGColor];
        [_cardContainer addSubview:_badgeLabel];

        CGFloat textPad = 14.0;
        _specsLabel = [[UILabel alloc] initWithFrame:CGRectMake(textPad, cardSize.height - 28, cardSize.width - textPad * 2, 16)];
        _specsLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
        _specsLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];
        _specsLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_cardContainer addSubview:_specsLabel];

        _hostLabel = [[UILabel alloc] initWithFrame:CGRectMake(textPad, cardSize.height - 52, cardSize.width - textPad * 2, 22)];
        _hostLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
        _hostLabel.textColor = [UIColor whiteColor];
        _hostLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_cardContainer addSubview:_hostLabel];

        CGFloat barW = 46.0;
        CGFloat barH = 4.0;
        _statusBar = [[UIView alloc] initWithFrame:CGRectMake((cardSize.width - barW) / 2.0, cardSize.height + 7.0, barW, barH)];
        _statusBar.layer.cornerRadius = barH / 2.0;
        _statusBar.userInteractionEnabled = NO;
        [self addSubview:_statusBar];
    } else {
        _hostLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, cardSize.height - 44, cardSize.width - 24, 24)];
        _hostLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        _hostLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.88];
        _hostLabel.textAlignment = NSTextAlignmentCenter;
        _hostLabel.text = @"Ajouter un PC";
        [_cardContainer addSubview:_hostLabel];
    }

    CGFloat overlaySize = isAdd ? 44.0 : 38.0;
    CGFloat overlayY = isAdd ? (cardSize.height - overlaySize) / 2.0 - 12.0 : (cardSize.height - overlaySize) / 2.0 - 10.0;
    _hostOverlay = [[UIImageView alloc] initWithFrame:CGRectMake((cardSize.width - overlaySize) / 2.0, overlayY, overlaySize, overlaySize)];
    _hostOverlay.contentMode = UIViewContentModeScaleAspectFit;
    _hostOverlay.userInteractionEnabled = NO;
    [_cardContainer addSubview:_hostOverlay];

    _hostSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    _hostSpinner.color = [UIColor whiteColor];
    _hostSpinner.center = _hostOverlay.center;
    _hostSpinner.userInteractionEnabled = NO;
    _hostSpinner.hidesWhenStopped = YES;
    [_cardContainer addSubview:_hostSpinner];

    [self addTarget:self action:@selector(hostButtonSelected:) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(hostButtonDeselected:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchCancel | UIControlEventTouchDragExit];

#if !TARGET_OS_TV
    self.pointerInteractionEnabled = YES;
    self.focusEffect = [UIFocusHaloEffect effectWithRoundedRect:CGRectInset(_cardContainer.frame, -4.0, -4.0)
                                                  cornerRadius:18.0
                                                         curve:kCACornerCurveContinuous];
#endif
}

- (void) hostButtonSelected:(id)sender {
    [UIView animateWithDuration:0.12 animations:^{
        self->_cardContainer.transform = CGAffineTransformMakeScale(0.97, 0.97);
        self->_cardContainer.alpha = 0.85;
    }];
}

- (void) hostButtonDeselected:(id)sender {
    [UIView animateWithDuration:0.15 animations:^{
        self->_cardContainer.transform = CGAffineTransformIdentity;
        self->_cardContainer.alpha = 1.0;
    }];
}

- (id) initForAddWithCallback:(id<HostCallback>)callback {
    self = [super init];
    if (self) {
        _callback = callback;
        [self setupCardLayoutForAdd:YES];
        [_hostOverlay setImage:[UIImage imageNamed:@"AddOverlayIcon"]];
        [self addTarget:self action:@selector(addClicked) forControlEvents:UIControlEventPrimaryActionTriggered];
    }
    return self;
}

- (id) initWithComputer:(TemporaryHost*)host andCallback:(id<HostCallback>)callback {
    self = [super init];
    if (self) {
        _host = host;
        _callback = callback;
        [self setupCardLayoutForAdd:NO];

#if !TARGET_OS_TV
        UIContextMenuInteraction* rightClickInteraction = [[UIContextMenuInteraction alloc] initWithDelegate:self];
        [self addInteraction:rightClickInteraction];
#else
        UILongPressGestureRecognizer* longPressRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hostLongClicked:)];
        [self addGestureRecognizer:longPressRecognizer];
#endif

        [self addTarget:self action:@selector(hostClicked) forControlEvents:UIControlEventPrimaryActionTriggered];
        [self updateContentsForHost:host];
    }
    return self;
}

- (void)didMoveToSuperview {
    if (self.superview != nil && _host != nil) {
        [self updateLoop];
    }
}

- (void) updateContentsForHost:(TemporaryHost*)host {
    if (_isAddCard || host == nil) return;

    _hostIcon.image = [UIComputerView wallpaperImageForHostUuid:host.uuid];
    _hostLabel.text = [UIComputerView displayNameForHost:host];

    BOOL isOnline = (host.state == StateOnline);
    BOOL isUnpaired = (isOnline && host.pairState == PairStateUnpaired);
    BOOL isOffline = (host.state == StateOffline);

    NSString *specs = [UIComputerView specsForHost:host];
    if (specs.length == 0) {
        specs = isOffline ? @"Hors ligne" : (isUnpaired ? @"Appairage requis" : @"Orcraft Host");
    }
    _specsLabel.text = specs;

    if (isOnline && !isUnpaired) {
        [_hostSpinner stopAnimating];
        [_hostOverlay setImage:nil];
        _hostIcon.alpha = 1.0;
        _badgeLabel.text = @"PC Connecté";
        _statusBar.backgroundColor = [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:1.0];
        _statusBar.layer.shadowColor = _statusBar.backgroundColor.CGColor;
        _statusBar.layer.shadowRadius = 6.0;
        _statusBar.layer.shadowOpacity = 0.85;
        _statusBar.layer.shadowOffset = CGSizeZero;
    } else if (isUnpaired) {
        [_hostSpinner stopAnimating];
        [_hostOverlay setImage:[UIImage imageNamed:@"LockedOverlayIcon"]];
        _hostIcon.alpha = 0.88;
        _badgeLabel.text = @"Non appairé";
        _statusBar.backgroundColor = [UIColor colorWithRed:0.96 green:0.62 blue:0.04 alpha:1.0];
        _statusBar.layer.shadowColor = _statusBar.backgroundColor.CGColor;
        _statusBar.layer.shadowRadius = 5.0;
        _statusBar.layer.shadowOpacity = 0.7;
        _statusBar.layer.shadowOffset = CGSizeZero;
    } else if (isOffline) {
        [_hostSpinner stopAnimating];
        [_hostOverlay setImage:[UIImage imageNamed:@"ErrorOverlayIcon"]];
        _hostIcon.alpha = 0.45;
        _badgeLabel.text = @"Hors ligne";
        _statusBar.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.28];
        _statusBar.layer.shadowOpacity = 0.0;
    } else {
        [_hostSpinner startAnimating];
        [_hostOverlay setImage:nil];
        _hostIcon.alpha = 0.55;
        _badgeLabel.text = @"Recherche...";
        _statusBar.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.28];
        _statusBar.layer.shadowOpacity = 0.0;
    }

    [_badgeLabel sizeToFit];
    CGRect badgeFrame = _badgeLabel.frame;
    badgeFrame.size.width += 18.0;
    badgeFrame.size.height = 24.0;
    badgeFrame.origin = CGPointMake(12.0, 12.0);
    _badgeLabel.frame = badgeFrame;
}

- (void) updateLoop {
    if (self.superview == nil) {
        return;
    }

    [self updateContentsForHost:_host];
    [self performSelector:@selector(updateLoop) withObject:self afterDelay:REFRESH_CYCLE];
}

- (void) hostLongClicked:(UILongPressGestureRecognizer*)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [_callback hostLongClicked:_host view:self];
    }
}

#if !TARGET_OS_TV
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                        configurationForMenuAtLocation:(CGPoint)location {
    [self cancelTrackingWithEvent:nil];
    [_callback hostLongClicked:_host view:self];
    return nil;
}
#endif

- (void) hostClicked {
    [_callback hostClicked:_host view:self];
}

- (void) addClicked {
    [_callback addHostClicked];
}

@end
