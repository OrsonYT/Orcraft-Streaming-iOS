//
//  QuickMenuOverlayView.m
//  Moonlight
//
//  Copyright © 2026 Moonlight Game Streaming Project. All rights reserved.
//

#import "QuickMenuOverlayView.h"
#include <Limelight.h>

@implementation QuickMenuOverlayView {
    TemporarySettings *_settings;
    UIButton *_topPillButton;
    UIView *_poorConnectionIsland;
    UIView *_backdropView;
    UISegmentedControl *_touchModeSegment;
    UIView *_bottomBar;
    UIView *_shortcutsPanel;
    UIView *_settingsPanel;
    UIView *_statsCard;
    UILabel *_statsStatusLabel;
    UIView *_statsStatusDot;
    UILabel *_statsBodyLabel;
    NSTimer *_statsTimer;
    NSTimer *_adaptiveTimer;
    NSTimer *_bitrateDebounceTimer;
    UILabel *_bitrateValueLabel;
    UILabel *_bitrateHintLabel;
    UISlider *_bitrateSlider;
    BOOL _isPoorConnection;
    BOOL _adaptiveBitrateEnabled;
    NSInteger _liveBitrateKbps;
    NSInteger _pendingLiveBitrateKbps;
    NSInteger _adaptiveGoodTicks;
    NSInteger _adaptiveCooldownTicks;
    double _baselineRttMs;
    UIView *_restartOverlay;
    UIImageView *_restartSpinnerIcon;
}

- (instancetype)initWithSettings:(TemporarySettings *)settings delegate:(id<QuickMenuOverlayDelegate>)delegate {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _settings = settings;
        _delegate = delegate;
        self.backgroundColor = [UIColor clearColor];
        self.translatesAutoresizingMaskIntoConstraints = NO;
        [self buildUI];
    }
    return self;
}

// Pass touches through to StreamView when only the top pill is visible
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self) {
        return nil;
    }
    return hit;
}

- (void)buildUI {
    // 1. Always-visible top-center circular button with Moonlight logo
    _topPillButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _topPillButton.translatesAutoresizingMaskIntoConstraints = NO;
    UIImage *moonlightImg = [UIImage imageNamed:@"MoonlightLogo"];
    [_topPillButton setImage:moonlightImg forState:UIControlStateNormal];
    _topPillButton.imageView.contentMode = UIViewContentModeScaleAspectFill;
    _topPillButton.clipsToBounds = YES;
    _topPillButton.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.85];
    _topPillButton.layer.cornerRadius = 19;
    _topPillButton.layer.borderWidth = 1.5;
    _topPillButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.4].CGColor;
    [_topPillButton addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_topPillButton];

    [NSLayoutConstraint activateConstraints:@[
        [_topPillButton.topAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.topAnchor constant:6],
        [_topPillButton.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [_topPillButton.widthAnchor constraintEqualToConstant:38],
        [_topPillButton.heightAnchor constraintEqualToConstant:38],
    ]];

    // 1b. Dynamic Island poor-connection pill at top-center
    _poorConnectionIsland = [[UIView alloc] init];
    _poorConnectionIsland.translatesAutoresizingMaskIntoConstraints = NO;
    _poorConnectionIsland.backgroundColor = [UIColor colorWithRed:0.02 green:0.024 blue:0.03 alpha:0.95];
    _poorConnectionIsland.layer.cornerRadius = 18;
    _poorConnectionIsland.layer.borderWidth = 1.0;
    _poorConnectionIsland.layer.borderColor = [UIColor colorWithRed:0.94 green:0.27 blue:0.27 alpha:0.55].CGColor;
    _poorConnectionIsland.hidden = YES;
    _poorConnectionIsland.alpha = 0.0;
    UITapGestureRecognizer *islandTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(showMenu)];
    [_poorConnectionIsland addGestureRecognizer:islandTap];

    UIStackView *islandRow = [[UIStackView alloc] init];
    islandRow.translatesAutoresizingMaskIntoConstraints = NO;
    islandRow.axis = UILayoutConstraintAxisHorizontal;
    islandRow.alignment = UIStackViewAlignmentCenter;
    islandRow.spacing = 8;

    UIImageSymbolConfiguration *symCfg = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold];
    UIImage *perfImg = [UIImage systemImageNamed:@"gauge.with.dots.needle.33percent" withConfiguration:symCfg];
    if (perfImg == nil) {
        perfImg = [UIImage systemImageNamed:@"speedometer" withConfiguration:symCfg];
    }
    UIImageView *perfIcon = [[UIImageView alloc] initWithImage:perfImg];
    perfIcon.tintColor = [UIColor colorWithRed:0.94 green:0.27 blue:0.27 alpha:1.0];
    perfIcon.contentMode = UIViewContentModeScaleAspectFit;

    UILabel *poorLabel = [[UILabel alloc] init];
    poorLabel.text = @"Mauvaise connexion";
    poorLabel.textColor = [UIColor whiteColor];
    poorLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];

    UIView *redDot = [[UIView alloc] init];
    redDot.translatesAutoresizingMaskIntoConstraints = NO;
    redDot.backgroundColor = [UIColor colorWithRed:0.94 green:0.27 blue:0.27 alpha:1.0];
    redDot.layer.cornerRadius = 3.5;
    [NSLayoutConstraint activateConstraints:@[
        [redDot.widthAnchor constraintEqualToConstant:7],
        [redDot.heightAnchor constraintEqualToConstant:7],
    ]];

    [islandRow addArrangedSubview:perfIcon];
    [islandRow addArrangedSubview:poorLabel];
    [islandRow addArrangedSubview:redDot];
    [_poorConnectionIsland addSubview:islandRow];
    [self addSubview:_poorConnectionIsland];

    [NSLayoutConstraint activateConstraints:@[
        [islandRow.topAnchor constraintEqualToAnchor:_poorConnectionIsland.topAnchor constant:8],
        [islandRow.bottomAnchor constraintEqualToAnchor:_poorConnectionIsland.bottomAnchor constant:-8],
        [islandRow.leadingAnchor constraintEqualToAnchor:_poorConnectionIsland.leadingAnchor constant:14],
        [islandRow.trailingAnchor constraintEqualToAnchor:_poorConnectionIsland.trailingAnchor constant:-14],
        [_poorConnectionIsland.topAnchor constraintEqualToAnchor:_topPillButton.bottomAnchor constant:6],
        [_poorConnectionIsland.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    ]];

    _adaptiveBitrateEnabled = [[NSUserDefaults standardUserDefaults] boolForKey:@"orcraft_adaptive_bitrate"];
    _liveBitrateKbps = [_settings.bitrate integerValue];
    if (_adaptiveBitrateEnabled) {
        [self startAdaptiveTimer];
    }

    // 2. Full-screen backdrop (hidden initially)
    _backdropView = [[UIView alloc] init];
    _backdropView.translatesAutoresizingMaskIntoConstraints = NO;
    _backdropView.backgroundColor = [UIColor colorWithRed:0.03 green:0.04 blue:0.08 alpha:0.65];
    _backdropView.hidden = YES;
    UITapGestureRecognizer *dismissTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackdropTap:)];
    dismissTap.cancelsTouchesInView = NO;
    [_backdropView addGestureRecognizer:dismissTap];
    [self addSubview:_backdropView];

    [NSLayoutConstraint activateConstraints:@[
        [_backdropView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_backdropView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [_backdropView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_backdropView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    ]];

    // Top-center close button inside overlay
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    UIImageSymbolConfiguration *closeCfg = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightBold];
    [closeBtn setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:closeCfg] forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor whiteColor];
    closeBtn.backgroundColor = [UIColor colorWithRed:0.10 green:0.13 blue:0.21 alpha:0.95];
    closeBtn.layer.cornerRadius = 16;
    closeBtn.layer.borderWidth = 1;
    closeBtn.layer.borderColor = [UIColor colorWithRed:0.39 green:0.40 blue:0.95 alpha:0.8].CGColor;
    [closeBtn addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
    [_backdropView addSubview:closeBtn];

    // Top-right touch mode pill: Trackpad | Mouse | Touch
    _touchModeSegment = [[UISegmentedControl alloc] initWithItems:@[@"Trackpad", @"Souris", @"Tactile"]];
    _touchModeSegment.translatesAutoresizingMaskIntoConstraints = NO;
    _touchModeSegment.selectedSegmentIndex = _settings.touchMode;
    _touchModeSegment.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.95];
    _touchModeSegment.selectedSegmentTintColor = [UIColor colorWithRed:0.39 green:0.40 blue:0.95 alpha:1.0];
    [_touchModeSegment setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:0.85 alpha:1.0], NSFontAttributeName: [UIFont boldSystemFontOfSize:12]} forState:UIControlStateNormal];
    [_touchModeSegment setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor], NSFontAttributeName: [UIFont boldSystemFontOfSize:12]} forState:UIControlStateSelected];
    [_touchModeSegment addTarget:self action:@selector(touchModeChanged:) forControlEvents:UIControlEventValueChanged];
    [_backdropView addSubview:_touchModeSegment];

    [NSLayoutConstraint activateConstraints:@[
        [closeBtn.topAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.topAnchor constant:8],
        [closeBtn.centerXAnchor constraintEqualToAnchor:_backdropView.centerXAnchor],
        [closeBtn.widthAnchor constraintEqualToConstant:44],
        [closeBtn.heightAnchor constraintEqualToConstant:28],

        [_touchModeSegment.topAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.topAnchor constant:8],
        [_touchModeSegment.trailingAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.trailingAnchor constant:-14],
        [_touchModeSegment.heightAnchor constraintEqualToConstant:30],
    ]];

    // Top-left live Usage Stats card
    _statsCard = [self buildStatsCard];
    [_backdropView addSubview:_statsCard];

    [NSLayoutConstraint activateConstraints:@[
        [_statsCard.topAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.topAnchor constant:8],
        [_statsCard.leadingAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.leadingAnchor constant:14],
        [_statsCard.widthAnchor constraintEqualToConstant:195],
    ]];

    // Bottom action bar
    _bottomBar = [[UIView alloc] init];
    _bottomBar.translatesAutoresizingMaskIntoConstraints = NO;
    _bottomBar.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.95];
    _bottomBar.layer.cornerRadius = 16;
    _bottomBar.layer.borderWidth = 1;
    _bottomBar.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.2].CGColor;
    [_backdropView addSubview:_bottomBar];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.distribution = UIStackViewDistributionFillEqually;
    stack.spacing = 4;
    [_bottomBar addSubview:stack];

    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"house.fill" title:@"Home" action:@selector(onQuit)]];
    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"gearshape.fill" title:@"Settings" action:@selector(onToggleSettings)]];
    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"arrow.clockwise" title:@"Restart" action:@selector(onRestart)]];
    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"keyboard" title:@"Keyboard" action:@selector(onKeyboard)]];
    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"command" title:@"Shortcuts" action:@selector(onToggleShortcuts)]];
    [stack addArrangedSubview:[self makeBarButtonWithSymbol:@"gamecontroller.fill" title:@"Controller" action:@selector(onVirtualController)]];

    [NSLayoutConstraint activateConstraints:@[
        [_bottomBar.bottomAnchor constraintEqualToAnchor:_backdropView.safeAreaLayoutGuide.bottomAnchor constant:-10],
        [_bottomBar.centerXAnchor constraintEqualToAnchor:_backdropView.centerXAnchor],
        [_bottomBar.heightAnchor constraintEqualToConstant:62],
        [_bottomBar.widthAnchor constraintLessThanOrEqualToAnchor:_backdropView.safeAreaLayoutGuide.widthAnchor constant:-16],

        [stack.topAnchor constraintEqualToAnchor:_bottomBar.topAnchor constant:5],
        [stack.bottomAnchor constraintEqualToAnchor:_bottomBar.bottomAnchor constant:-5],
        [stack.leadingAnchor constraintEqualToAnchor:_bottomBar.leadingAnchor constant:8],
        [stack.trailingAnchor constraintEqualToAnchor:_bottomBar.trailingAnchor constant:-8],
    ]];

    // Sub-panels (constrained cleanly between top close button and bottom bar so they never overlap)
    _shortcutsPanel = [self buildShortcutsPanel];
    [_backdropView addSubview:_shortcutsPanel];

    _settingsPanel = [self buildSettingsPanel];
    [_backdropView addSubview:_settingsPanel];

    NSLayoutConstraint *settingsIdealW = [_settingsPanel.widthAnchor constraintEqualToConstant:340];
    settingsIdealW.priority = UILayoutPriorityDefaultHigh;
    NSLayoutConstraint *settingsCenterY = [_settingsPanel.centerYAnchor constraintEqualToAnchor:_backdropView.centerYAnchor constant:-18];
    settingsCenterY.priority = UILayoutPriorityDefaultLow;
    NSLayoutConstraint *shortcutsCenterY = [_shortcutsPanel.centerYAnchor constraintEqualToAnchor:_backdropView.centerYAnchor constant:-18];
    shortcutsCenterY.priority = UILayoutPriorityDefaultLow;

    [NSLayoutConstraint activateConstraints:@[
        [_shortcutsPanel.centerXAnchor constraintEqualToAnchor:_backdropView.centerXAnchor],
        shortcutsCenterY,
        [_shortcutsPanel.topAnchor constraintGreaterThanOrEqualToAnchor:closeBtn.bottomAnchor constant:8],
        [_shortcutsPanel.bottomAnchor constraintLessThanOrEqualToAnchor:_bottomBar.topAnchor constant:-10],
        [_shortcutsPanel.widthAnchor constraintLessThanOrEqualToAnchor:_backdropView.safeAreaLayoutGuide.widthAnchor constant:-24],

        [_settingsPanel.centerXAnchor constraintEqualToAnchor:_backdropView.centerXAnchor],
        settingsCenterY,
        [_settingsPanel.topAnchor constraintGreaterThanOrEqualToAnchor:closeBtn.bottomAnchor constant:8],
        [_settingsPanel.bottomAnchor constraintLessThanOrEqualToAnchor:_bottomBar.topAnchor constant:-10],
        settingsIdealW,
        [_settingsPanel.widthAnchor constraintLessThanOrEqualToAnchor:_backdropView.safeAreaLayoutGuide.widthAnchor constant:-24],
    ]];
}

- (UIView *)makeBarButtonWithSymbol:(NSString *)symbolName title:(NSString *)title action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
    cfg.image = [UIImage systemImageNamed:symbolName withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightMedium]];
    cfg.imagePlacement = NSDirectionalRectEdgeTop;
    cfg.imagePadding = 4;
    cfg.contentInsets = NSDirectionalEdgeInsetsMake(4, 4, 4, 4);
    cfg.baseForegroundColor = [UIColor whiteColor];
    NSMutableAttributedString *attrTitle = [[NSMutableAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:10 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.90 alpha:1.0]
    }];
    cfg.attributedTitle = attrTitle;
    btn.configuration = cfg;
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    NSLayoutConstraint *minW = [btn.widthAnchor constraintGreaterThanOrEqualToConstant:54];
    minW.priority = UILayoutPriorityDefaultHigh;
    minW.active = YES;
    return btn;
}

- (UIView *)buildShortcutsPanel {
    UIView *panel = [[UIView alloc] init];
    panel.translatesAutoresizingMaskIntoConstraints = NO;
    panel.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.96];
    panel.layer.cornerRadius = 14;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
    panel.hidden = YES;

    UIStackView *outer = [[UIStackView alloc] init];
    outer.translatesAutoresizingMaskIntoConstraints = NO;
    outer.axis = UILayoutConstraintAxisVertical;
    outer.spacing = 8;
    [panel addSubview:outer];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Shortcuts Windows";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:14];
    [outer addArrangedSubview:title];

    NSArray *rows = @[
        @[
            @{@"name": @"Win", @"vk": @(0x5B), @"mod": @(0)},
            @{@"name": @"Alt+Tab", @"vk": @(0x09), @"mod": @(MODIFIER_ALT)},
            @{@"name": @"Ctrl+Alt+Del", @"vk": @(0x2E), @"mod": @(MODIFIER_CTRL | MODIFIER_ALT)},
            @{@"name": @"Alt+F4", @"vk": @(0x73), @"mod": @(MODIFIER_ALT)},
        ],
        @[
            @{@"name": @"Win+D", @"vk": @(0x44), @"mod": @(MODIFIER_META)},
            @{@"name": @"Ctrl+Shift+Esc", @"vk": @(0x1B), @"mod": @(MODIFIER_CTRL | MODIFIER_SHIFT)},
            @{@"name": @"Win+Tab", @"vk": @(0x09), @"mod": @(MODIFIER_META)},
            @{@"name": @"Win+L", @"vk": @(0x4C), @"mod": @(MODIFIER_META)},
        ],
        @[
            @{@"name": @"Ctrl+C", @"vk": @(0x43), @"mod": @(MODIFIER_CTRL)},
            @{@"name": @"Ctrl+V", @"vk": @(0x56), @"mod": @(MODIFIER_CTRL)},
            @{@"name": @"Win+E", @"vk": @(0x45), @"mod": @(MODIFIER_META)},
            @{@"name": @"Esc", @"vk": @(0x1B), @"mod": @(0)},
        ],
    ];

    for (NSArray *rowItems in rows) {
        UIStackView *row = [[UIStackView alloc] init];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.spacing = 6;
        row.distribution = UIStackViewDistributionFillEqually;
        for (NSDictionary *item in rowItems) {
            UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
            [b setTitle:item[@"name"] forState:UIControlStateNormal];
            [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            b.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
            b.backgroundColor = [UIColor colorWithRed:0.12 green:0.15 blue:0.25 alpha:1.0];
            b.layer.cornerRadius = 8;
            b.contentEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
            b.tag = ([item[@"vk"] integerValue] << 8) | [item[@"mod"] integerValue];
            [b addTarget:self action:@selector(onShortcutTapped:) forControlEvents:UIControlEventTouchUpInside];
            [row addArrangedSubview:b];
        }
        [outer addArrangedSubview:row];
    }

    // Bidirectional clipboard sync row
    UIStackView *clipRow = [[UIStackView alloc] init];
    clipRow.axis = UILayoutConstraintAxisHorizontal;
    clipRow.spacing = 8;
    clipRow.distribution = UIStackViewDistributionFillEqually;

    UIButton *sendClip = [UIButton buttonWithType:UIButtonTypeSystem];
    [sendClip setTitle:@"Presse-papiers → PC" forState:UIControlStateNormal];
    [sendClip setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    sendClip.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    sendClip.backgroundColor = [UIColor colorWithRed:0.17 green:0.21 blue:0.34 alpha:1.0];
    sendClip.layer.cornerRadius = 8;
    sendClip.layer.borderWidth = 1;
    sendClip.layer.borderColor = [UIColor colorWithRed:0.96 green:0.62 blue:0.04 alpha:0.55].CGColor;
    sendClip.contentEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
    [sendClip addTarget:self action:@selector(onSendClipboard) forControlEvents:UIControlEventTouchUpInside];
    [clipRow addArrangedSubview:sendClip];

    UIButton *recvClip = [UIButton buttonWithType:UIButtonTypeSystem];
    [recvClip setTitle:@"PC → Appareil" forState:UIControlStateNormal];
    [recvClip setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    recvClip.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    recvClip.backgroundColor = [UIColor colorWithRed:0.17 green:0.21 blue:0.34 alpha:1.0];
    recvClip.layer.cornerRadius = 8;
    recvClip.layer.borderWidth = 1;
    recvClip.layer.borderColor = [UIColor colorWithRed:0.96 green:0.62 blue:0.04 alpha:0.55].CGColor;
    recvClip.contentEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
    [recvClip addTarget:self action:@selector(onReceiveClipboard) forControlEvents:UIControlEventTouchUpInside];
    [clipRow addArrangedSubview:recvClip];

    [outer addArrangedSubview:clipRow];

    [NSLayoutConstraint activateConstraints:@[
        [outer.topAnchor constraintEqualToAnchor:panel.topAnchor constant:14],
        [outer.bottomAnchor constraintEqualToAnchor:panel.bottomAnchor constant:-14],
        [outer.leadingAnchor constraintEqualToAnchor:panel.leadingAnchor constant:14],
        [outer.trailingAnchor constraintEqualToAnchor:panel.trailingAnchor constant:-14],
    ]];
    return panel;
}

- (UIView *)buildSettingsPanel {
    UIView *panel = [[UIView alloc] init];
    panel.translatesAutoresizingMaskIntoConstraints = NO;
    panel.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.96];
    panel.layer.cornerRadius = 14;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
    panel.hidden = YES;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsVerticalScrollIndicator = YES;
    scroll.alwaysBounceVertical = NO;
    [panel addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 7;
    [scroll addSubview:stack];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Network & Bitrate";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:14];
    [stack addArrangedSubview:title];

    _bitrateValueLabel = [[UILabel alloc] init];
    _bitrateValueLabel.textColor = [UIColor colorWithRed:0.51 green:0.55 blue:0.97 alpha:1.0];
    _bitrateValueLabel.font = [UIFont boldSystemFontOfSize:13];
    _bitrateValueLabel.text = [NSString stringWithFormat:@"%.1f Mbps", [_settings.bitrate floatValue] / 1000.0f];
    [stack addArrangedSubview:_bitrateValueLabel];

    _bitrateSlider = [[UISlider alloc] init];
    _bitrateSlider.minimumValue = 1000;
    _bitrateSlider.maximumValue = 150000;
    _bitrateSlider.value = MAX(1000, MIN(150000, [_settings.bitrate floatValue]));
    [_bitrateSlider addTarget:self action:@selector(onBitrateSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:_bitrateSlider];

    _bitrateHintLabel = [[UILabel alloc] init];
    _bitrateHintLabel.text = @"Appliqué en direct sans redémarrer le stream.";
    _bitrateHintLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    _bitrateHintLabel.font = [UIFont systemFontOfSize:11];
    _bitrateHintLabel.numberOfLines = 0;
    [stack addArrangedSubview:_bitrateHintLabel];

    UIStackView *adaptiveRow = [[UIStackView alloc] init];
    adaptiveRow.axis = UILayoutConstraintAxisHorizontal;
    adaptiveRow.alignment = UIStackViewAlignmentCenter;
    adaptiveRow.spacing = 8;

    UILabel *adaptiveLabel = [[UILabel alloc] init];
    adaptiveLabel.text = @"Bitrate adaptatif (auto réseau)";
    adaptiveLabel.textColor = [UIColor whiteColor];
    adaptiveLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    adaptiveLabel.numberOfLines = 2;

    UISwitch *adaptiveSwitch = [[UISwitch alloc] init];
    adaptiveSwitch.on = [[NSUserDefaults standardUserDefaults] boolForKey:@"orcraft_adaptive_bitrate"];
    [adaptiveSwitch addTarget:self action:@selector(onAdaptiveBitrateToggled:) forControlEvents:UIControlEventValueChanged];

    [adaptiveRow addArrangedSubview:adaptiveLabel];
    [adaptiveRow addArrangedSubview:adaptiveSwitch];
    [stack addArrangedSubview:adaptiveRow];

    [[NSUserDefaults standardUserDefaults] registerDefaults:@{@"windowsTouchKeyboard": @YES}];
    UIStackView *kbRow = [[UIStackView alloc] init];
    kbRow.axis = UILayoutConstraintAxisHorizontal;
    kbRow.alignment = UIStackViewAlignmentCenter;
    kbRow.spacing = 8;

    UILabel *kbLabel = [[UILabel alloc] init];
    kbLabel.text = @"Clavier visuel Windows (tactile)";
    kbLabel.textColor = [UIColor whiteColor];
    kbLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    kbLabel.numberOfLines = 2;

    UISwitch *kbSwitch = [[UISwitch alloc] init];
    kbSwitch.on = [[NSUserDefaults standardUserDefaults] boolForKey:@"windowsTouchKeyboard"];
    [kbSwitch addTarget:self action:@selector(onWindowsTouchKeyboardToggled:) forControlEvents:UIControlEventValueChanged];

    [kbRow addArrangedSubview:kbLabel];
    [kbRow addArrangedSubview:kbSwitch];
    [stack addArrangedSubview:kbRow];

    // Windows DPI Display Scale picker (Auto / 100%..300%)
    UIStackView *scaleRow = [[UIStackView alloc] init];
    scaleRow.axis = UILayoutConstraintAxisHorizontal;
    scaleRow.alignment = UIStackViewAlignmentCenter;
    scaleRow.spacing = 8;

    UILabel *scaleLabel = [[UILabel alloc] init];
    scaleLabel.text = @"Échelle Windows";
    scaleLabel.textColor = [UIColor whiteColor];
    scaleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];

    NSInteger currentScale = [[NSUserDefaults standardUserDefaults] integerForKey:@"windowsDisplayScale"];
    UIButton *scaleBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [scaleBtn setTitle:(currentScale >= 100 ? [NSString stringWithFormat:@"%ld%%", (long)currentScale] : @"Auto") forState:UIControlStateNormal];
    [scaleBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    scaleBtn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    scaleBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    scaleBtn.layer.cornerRadius = 8;
    scaleBtn.contentEdgeInsets = UIEdgeInsetsMake(5, 10, 5, 10);

    NSArray<NSNumber *> *scales = @[@0, @100, @125, @150, @175, @200, @225, @250, @300];
    NSMutableArray<UIAction *> *scaleActions = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;
    __weak UIButton *weakScaleBtn = scaleBtn;
    for (NSNumber *s in scales) {
        NSInteger val = [s integerValue];
        NSString *title = (val == 0) ? @"Auto (Ne pas modifier)" : [NSString stringWithFormat:@"%ld%%", (long)val];
        UIAction *act = [UIAction actionWithTitle:title image:nil identifier:nil handler:^(__kindof UIAction * _Nonnull action) {
            [[NSUserDefaults standardUserDefaults] setInteger:val forKey:@"windowsDisplayScale"];
            [weakScaleBtn setTitle:(val >= 100 ? [NSString stringWithFormat:@"%ld%%", (long)val] : @"Auto") forState:UIControlStateNormal];
            [weakSelf.delegate quickMenuDidChangeWindowsDisplayScale:val];
        }];
        act.state = (val == currentScale) ? UIMenuElementStateOn : UIMenuElementStateOff;
        [scaleActions addObject:act];
    }
    scaleBtn.menu = [UIMenu menuWithTitle:@"Mise à l'échelle Windows" children:scaleActions];
    scaleBtn.showsMenuAsPrimaryAction = YES;

    [scaleRow addArrangedSubview:scaleLabel];
    [scaleRow addArrangedSubview:scaleBtn];
    [stack addArrangedSubview:scaleRow];

    NSLayoutConstraint *scrollIdealH = [scroll.heightAnchor constraintEqualToAnchor:stack.heightAnchor constant:24];
    scrollIdealH.priority = UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:panel.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:panel.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:panel.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:panel.trailingAnchor],
        scrollIdealH,

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:12],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-12],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-16],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-32],
    ]];
    return panel;
}

- (UIView *)buildStatsCard {
    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.15 alpha:0.92];
    card.layer.cornerRadius = 12;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 6;
    [card addSubview:stack];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Usage stats";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:13];
    [stack addArrangedSubview:title];

    UIStackView *statusRow = [[UIStackView alloc] init];
    statusRow.axis = UILayoutConstraintAxisHorizontal;
    statusRow.alignment = UIStackViewAlignmentCenter;
    statusRow.spacing = 6;

    _statsStatusDot = [[UIView alloc] init];
    _statsStatusDot.translatesAutoresizingMaskIntoConstraints = NO;
    _statsStatusDot.backgroundColor = [UIColor colorWithRed:0.29 green:0.87 blue:0.50 alpha:1.0];
    _statsStatusDot.layer.cornerRadius = 4;
    [NSLayoutConstraint activateConstraints:@[
        [_statsStatusDot.widthAnchor constraintEqualToConstant:8],
        [_statsStatusDot.heightAnchor constraintEqualToConstant:8],
    ]];

    _statsStatusLabel = [[UILabel alloc] init];
    _statsStatusLabel.text = @"Great";
    _statsStatusLabel.textColor = [UIColor colorWithRed:0.29 green:0.87 blue:0.50 alpha:1.0];
    _statsStatusLabel.font = [UIFont boldSystemFontOfSize:12];

    [statusRow addArrangedSubview:_statsStatusDot];
    [statusRow addArrangedSubview:_statsStatusLabel];
    [statusRow addArrangedSubview:[[UIView alloc] init]];
    [stack addArrangedSubview:statusRow];

    _statsBodyLabel = [[UILabel alloc] init];
    _statsBodyLabel.numberOfLines = 0;
    _statsBodyLabel.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
    _statsBodyLabel.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightMedium];
    [stack addArrangedSubview:_statsBodyLabel];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:10],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
    ]];
    return card;
}

- (void)refreshStats {
    uint32_t rtt = 0, variance = 0;
    BOOL hasRtt = LiGetEstimatedRttInfo(&rtt, &variance);

    UIColor *statusColor = [UIColor colorWithRed:0.29 green:0.87 blue:0.50 alpha:1.0];
    NSString *statusText = @"Great";
    if (hasRtt && rtt >= 80) {
        statusColor = [UIColor colorWithRed:0.97 green:0.44 blue:0.44 alpha:1.0];
        statusText = @"Poor";
    } else if (hasRtt && rtt >= 40) {
        statusColor = [UIColor colorWithRed:0.98 green:0.80 blue:0.08 alpha:1.0];
        statusText = @"Good";
    }
    _statsStatusDot.backgroundColor = statusColor;
    _statsStatusLabel.textColor = statusColor;
    _statsStatusLabel.text = statusText;

    NSString *rttStr = hasRtt ? [NSString stringWithFormat:@"%u ms (±%u)", rtt, variance] : @"-- ms";
    float mbps = [_settings.bitrate floatValue] / 1000.0f;
    _statsBodyLabel.text = [NSString stringWithFormat:@"Res: %dx%d @ %d FPS\nBitrate: %.1f Mbps\nLatency: %@",
                            [_settings.width intValue], [_settings.height intValue],
                            [_settings.framerate intValue], mbps, rttStr];
}

- (void)handleBackdropTap:(UITapGestureRecognizer *)gr {
    CGPoint pt = [gr locationInView:_backdropView];
    if (CGRectContainsPoint(_bottomBar.frame, pt) ||
        CGRectContainsPoint(_touchModeSegment.frame, pt) ||
        CGRectContainsPoint(_statsCard.frame, pt) ||
        (!_shortcutsPanel.hidden && CGRectContainsPoint(_shortcutsPanel.frame, pt)) ||
        (!_settingsPanel.hidden && CGRectContainsPoint(_settingsPanel.frame, pt))) {
        return;
    }
    [self hideMenu];
}

- (void)showMenu {
    _shortcutsPanel.hidden = YES;
    _settingsPanel.hidden = YES;
    _backdropView.hidden = NO;
    _topPillButton.hidden = YES;
    [self refreshStats];
    [_statsTimer invalidate];
    _statsTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(refreshStats) userInfo:nil repeats:YES];
}

- (void)hideMenu {
    [_statsTimer invalidate];
    _statsTimer = nil;
    _backdropView.hidden = YES;
    _shortcutsPanel.hidden = YES;
    _settingsPanel.hidden = YES;
    _topPillButton.hidden = NO;
}

- (void)showRestartingOverlayWithSnapshot:(UIView *)snapshot {
    [self showTransitionOverlayWithSnapshot:snapshot text:@"Redémarrage du streaming..."];
}

- (void)showConnectingOverlayWithText:(NSString *)text {
    [self showTransitionOverlayWithSnapshot:nil text:text];
}

- (void)showTransitionOverlayWithSnapshot:(UIView *)snapshot text:(NSString *)text {
    [self hideRestartingOverlay];

    _restartOverlay = [[UIView alloc] init];
    _restartOverlay.translatesAutoresizingMaskIntoConstraints = NO;
    _restartOverlay.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.10 alpha:1.0];
    [self addSubview:_restartOverlay];

    [NSLayoutConstraint activateConstraints:@[
        [_restartOverlay.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_restartOverlay.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [_restartOverlay.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_restartOverlay.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    ]];

    if (snapshot != nil) {
        snapshot.translatesAutoresizingMaskIntoConstraints = NO;
        [_restartOverlay addSubview:snapshot];
        [NSLayoutConstraint activateConstraints:@[
            [snapshot.topAnchor constraintEqualToAnchor:_restartOverlay.topAnchor],
            [snapshot.bottomAnchor constraintEqualToAnchor:_restartOverlay.bottomAnchor],
            [snapshot.leadingAnchor constraintEqualToAnchor:_restartOverlay.leadingAnchor],
            [snapshot.trailingAnchor constraintEqualToAnchor:_restartOverlay.trailingAnchor],
        ]];
    }

    UIVisualEffectView *blurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    blurView.translatesAutoresizingMaskIntoConstraints = NO;
    [_restartOverlay addSubview:blurView];
    [NSLayoutConstraint activateConstraints:@[
        [blurView.topAnchor constraintEqualToAnchor:_restartOverlay.topAnchor],
        [blurView.bottomAnchor constraintEqualToAnchor:_restartOverlay.bottomAnchor],
        [blurView.leadingAnchor constraintEqualToAnchor:_restartOverlay.leadingAnchor],
        [blurView.trailingAnchor constraintEqualToAnchor:_restartOverlay.trailingAnchor],
    ]];

    UIStackView *centerStack = [[UIStackView alloc] init];
    centerStack.translatesAutoresizingMaskIntoConstraints = NO;
    centerStack.axis = UILayoutConstraintAxisVertical;
    centerStack.alignment = UIStackViewAlignmentCenter;
    centerStack.spacing = 18;
    [_restartOverlay addSubview:centerStack];

    UIView *badge = [[UIView alloc] init];
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.backgroundColor = [UIColor colorWithRed:0.08 green:0.11 blue:0.18 alpha:0.85];
    badge.layer.cornerRadius = 36;
    badge.layer.borderWidth = 1;
    badge.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
    [NSLayoutConstraint activateConstraints:@[
        [badge.widthAnchor constraintEqualToConstant:72],
        [badge.heightAnchor constraintEqualToConstant:72],
    ]];

    UIImageSymbolConfiguration *spinCfg = [UIImageSymbolConfiguration configurationWithPointSize:30 weight:UIImageSymbolWeightSemibold];
    _restartSpinnerIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.clockwise" withConfiguration:spinCfg]];
    _restartSpinnerIcon.tintColor = [UIColor whiteColor];
    _restartSpinnerIcon.translatesAutoresizingMaskIntoConstraints = NO;
    [badge addSubview:_restartSpinnerIcon];
    [NSLayoutConstraint activateConstraints:@[
        [_restartSpinnerIcon.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [_restartSpinnerIcon.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
    ]];

    CABasicAnimation *rotation = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    rotation.toValue = @(M_PI * 2.0);
    rotation.duration = 1.1;
    rotation.repeatCount = HUGE_VALF;
    [_restartSpinnerIcon.layer addAnimation:rotation forKey:@"restartSpin"];

    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont boldSystemFontOfSize:18];

    [centerStack addArrangedSubview:badge];
    [centerStack addArrangedSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [centerStack.centerXAnchor constraintEqualToAnchor:_restartOverlay.centerXAnchor],
        [centerStack.centerYAnchor constraintEqualToAnchor:_restartOverlay.centerYAnchor],
    ]];

    _backdropView.hidden = YES;
    _topPillButton.hidden = YES;
}

- (void)hideRestartingOverlay {
    if (_restartOverlay != nil) {
        [_restartSpinnerIcon.layer removeAllAnimations];
        [_restartOverlay removeFromSuperview];
        _restartOverlay = nil;
        _restartSpinnerIcon = nil;
        _topPillButton.hidden = NO;
    }
}

- (void)touchModeChanged:(UISegmentedControl *)sender {
    TouchMode mode = (TouchMode)sender.selectedSegmentIndex;
    _settings.touchMode = mode;
    [self.delegate quickMenuDidSelectTouchMode:mode];
}

- (void)onQuit {
    [self hideMenu];
    [self.delegate quickMenuDidRequestQuit];
}

- (void)onRestart {
    [self hideMenu];
    [self.delegate quickMenuDidRequestRestart];
}

- (void)onKeyboard {
    [self hideMenu];
    [self.delegate quickMenuDidRequestKeyboard];
}

- (void)onVirtualController {
    [self.delegate quickMenuDidToggleVirtualController];
}

- (void)onToggleShortcuts {
    BOOL show = _shortcutsPanel.hidden;
    _settingsPanel.hidden = YES;
    _shortcutsPanel.hidden = !show;
}

- (void)onToggleSettings {
    BOOL show = _settingsPanel.hidden;
    _shortcutsPanel.hidden = YES;
    _settingsPanel.hidden = !show;
}

- (void)onShortcutTapped:(UIButton *)sender {
    short vk = (short)((sender.tag >> 8) & 0xFF);
    char mod = (char)(sender.tag & 0xFF);
    LiSendKeyboardEvent(vk, KEY_ACTION_DOWN, mod);
    LiSendKeyboardEvent(vk, KEY_ACTION_UP, mod);
    [self hideMenu];
}

- (void)dealloc {
    [_statsTimer invalidate];
    [_adaptiveTimer invalidate];
    [_bitrateDebounceTimer invalidate];
}

- (void)setPoorConnection:(BOOL)poor {
    _isPoorConnection = poor;
    if (poor) {
        if (_poorConnectionIsland.hidden) {
            _poorConnectionIsland.hidden = NO;
            _poorConnectionIsland.alpha = 0.0;
            [UIView animateWithDuration:0.22 animations:^{
                self->_poorConnectionIsland.alpha = 1.0;
            }];
        }
    } else {
        if (!_poorConnectionIsland.hidden) {
            [UIView animateWithDuration:0.22 animations:^{
                self->_poorConnectionIsland.alpha = 0.0;
            } completion:^(BOOL finished) {
                if (!self->_isPoorConnection) {
                    self->_poorConnectionIsland.hidden = YES;
                }
            }];
        }
    }
}

- (void)updateBitrateHintText {
    if (_bitrateHintLabel == nil) return;
    NSInteger targetKbps = [_settings.bitrate integerValue];
    if (_adaptiveBitrateEnabled && _liveBitrateKbps > 0 && _liveBitrateKbps != targetKbps) {
        _bitrateHintLabel.text = [NSString stringWithFormat:@"Appliqué en direct • Bitrate actif : %.1f Mbps", _liveBitrateKbps / 1000.0f];
        _bitrateHintLabel.textColor = [UIColor colorWithRed:0.98 green:0.75 blue:0.14 alpha:1.0];
    } else {
        _bitrateHintLabel.text = @"Appliqué en direct sans redémarrer le stream.";
        _bitrateHintLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    }
}

- (void)startAdaptiveTimer {
    [_adaptiveTimer invalidate];
    _adaptiveTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(runAdaptiveBitrateTick) userInfo:nil repeats:YES];
}

- (void)runAdaptiveBitrateTick {
    if (!_adaptiveBitrateEnabled) return;
    NSInteger targetKbps = [_settings.bitrate integerValue];
    if (_liveBitrateKbps <= 0) _liveBitrateKbps = targetKbps;
    if (_adaptiveCooldownTicks > 0) _adaptiveCooldownTicks--;

    uint32_t rtt = 0, variance = 0;
    BOOL hasRtt = LiGetEstimatedRttInfo(&rtt, &variance);
    if (hasRtt && rtt > 0) {
        if (_baselineRttMs <= 0.0) {
            _baselineRttMs = (double)rtt;
        } else if (!_isPoorConnection && variance < 15) {
            _baselineRttMs = _baselineRttMs * 0.92 + (double)rtt * 0.08;
        }
    }

    NSInteger minKbps = MAX(2000, targetKbps / 5);
    BOOL rttSpike = (hasRtt && _baselineRttMs > 0.0 && (double)rtt > _baselineRttMs + 45.0 && variance > 12);
    BOOL degraded = _isPoorConnection || rttSpike;

    if (degraded) {
        _adaptiveGoodTicks = 0;
        if (_adaptiveCooldownTicks == 0 && _liveBitrateKbps > minKbps) {
            NSInteger nextKbps = MAX(minKbps, ((NSInteger)(_liveBitrateKbps * 0.80f) / 500) * 500);
            if (nextKbps != _liveBitrateKbps) {
                _liveBitrateKbps = nextKbps;
                _adaptiveCooldownTicks = 2;
                [self.delegate quickMenuDidApplyLiveBitrate:_liveBitrateKbps];
                [self updateBitrateHintText];
            }
        }
    } else {
        _adaptiveGoodTicks++;
        if (_adaptiveGoodTicks >= 6 && _adaptiveCooldownTicks == 0 && _liveBitrateKbps < targetKbps) {
            NSInteger nextKbps = MIN(targetKbps, MAX(_liveBitrateKbps + 1000, ((NSInteger)(_liveBitrateKbps * 1.12f) / 500) * 500));
            if (nextKbps != _liveBitrateKbps) {
                _liveBitrateKbps = nextKbps;
                _adaptiveCooldownTicks = 3;
                [self.delegate quickMenuDidApplyLiveBitrate:_liveBitrateKbps];
                [self updateBitrateHintText];
            }
        }
    }
}

- (void)onAdaptiveBitrateToggled:(UISwitch *)sender {
    _adaptiveBitrateEnabled = sender.isOn;
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:@"orcraft_adaptive_bitrate"];
    _adaptiveGoodTicks = 0;
    _adaptiveCooldownTicks = 0;
    [_adaptiveTimer invalidate];
    _adaptiveTimer = nil;
    _liveBitrateKbps = [_settings.bitrate integerValue];
    if (_adaptiveBitrateEnabled) {
        [self startAdaptiveTimer];
    } else {
        [self.delegate quickMenuDidApplyLiveBitrate:_liveBitrateKbps];
    }
    [self updateBitrateHintText];
}

- (void)onBitrateSliderChanged:(UISlider *)slider {
    NSInteger kbps = ((NSInteger)(slider.value / 1000.0f)) * 1000;
    _bitrateValueLabel.text = [NSString stringWithFormat:@"%.1f Mbps", kbps / 1000.0f];
    _settings.bitrate = @(kbps);
    _liveBitrateKbps = kbps;
    _pendingLiveBitrateKbps = kbps;
    [self.delegate quickMenuDidChangeBitrate:kbps];
    [_bitrateDebounceTimer invalidate];
    _bitrateDebounceTimer = [NSTimer scheduledTimerWithTimeInterval:0.15 target:self selector:@selector(flushPendingLiveBitrate) userInfo:nil repeats:NO];
    [self updateBitrateHintText];
}

- (void)flushPendingLiveBitrate {
    if (_pendingLiveBitrateKbps >= 500) {
        [self.delegate quickMenuDidApplyLiveBitrate:_pendingLiveBitrateKbps];
    }
}

- (void)onWindowsTouchKeyboardToggled:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:@"windowsTouchKeyboard"];
    [self.delegate quickMenuDidToggleWindowsTouchKeyboard:sender.isOn];
}

- (void)onSendClipboard {
    [self.delegate quickMenuSyncClipboardToHost];
    [self hideMenu];
}

- (void)onReceiveClipboard {
    [self.delegate quickMenuSyncClipboardFromHost];
    [self hideMenu];
}

@end
