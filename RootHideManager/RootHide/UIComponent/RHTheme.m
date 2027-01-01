#import "RHTheme.h"
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static UIColor *RHColor(UIColor * (^provider)(UITraitCollection *traits)) {
    return [UIColor colorWithDynamicProvider:provider];
}

static UIColor *RHHexColor(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:1.0];
}

static UIColor *RHResolvedColor(UIColor *color, UITraitCollection *traits) {
    return [color resolvedColorWithTraitCollection:traits];
}

@implementation RHTheme

+ (CGFloat)cardCornerRadius { return 26.0; }
+ (CGFloat)cardContentInset { return 16.0; }
+ (CGFloat)insetGroupedHorizontalInset { return 18.0; }
+ (CGFloat)rowTextInset { return 62.0; }

+ (void)applyPageLayoutToTableView:(UITableView *)tableView controller:(UIViewController *)controller {
    CGFloat margin = self.insetGroupedHorizontalInset;
    tableView.preservesSuperviewLayoutMargins = NO;
    tableView.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, margin, 0, margin);
    tableView.cellLayoutMarginsFollowReadableWidth = NO;
    tableView.sectionHeaderTopPadding = 0;
    tableView.sectionHeaderHeight = UITableViewAutomaticDimension;
    tableView.estimatedSectionHeaderHeight = 44;
    tableView.sectionFooterHeight = 0.01;
    tableView.estimatedSectionFooterHeight = 0;
    tableView.rowHeight = UITableViewAutomaticDimension;
    tableView.estimatedRowHeight = 60;
    tableView.separatorColor = self.separatorColor;
    tableView.separatorInset = UIEdgeInsetsMake(0, self.rowTextInset, 0, 16);
    UINavigationBar *bar = controller.navigationController.navigationBar;
    if (bar) {
        bar.preservesSuperviewLayoutMargins = NO;
        bar.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, margin, 0, margin);
    }
}

+ (UIView *)sectionHeaderWithTitle:(NSString *)title color:(UIColor *)color accessory:(UIView *)accessory {
    UIView *container = [UIView new];
    UILabel *label = [UILabel new];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = title;
    label.font = [self fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleFootnote];
    label.textColor = color ?: self.secondaryTextColor;
    label.adjustsFontForContentSizeCategory = YES;
    label.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [label setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [container addSubview:label];
    CGFloat inset = self.insetGroupedHorizontalInset + 4;
    NSMutableArray *constraints = [NSMutableArray arrayWithArray:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:inset],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:16],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-7]
    ]];
    if (accessory) {
        accessory.translatesAutoresizingMaskIntoConstraints = NO;
        [accessory setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [container addSubview:accessory];
        [constraints addObjectsFromArray:@[
            [accessory.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-inset],
            [accessory.centerYAnchor constraintEqualToAnchor:label.centerYAnchor],
            [label.trailingAnchor constraintLessThanOrEqualToAnchor:accessory.leadingAnchor constant:-12]
        ]];
    } else {
        [constraints addObject:[label.trailingAnchor constraintLessThanOrEqualToAnchor:container.trailingAnchor constant:-inset]];
    }
    [NSLayoutConstraint activateConstraints:constraints];
    return container;
}
+ (UIColor *)baseColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x131619 : 0xF0F2F7); }); }
+ (UIColor *)cardColor { return RHColor(^UIColor *(UITraitCollection *t) { if (UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled()) return [UIColor.secondarySystemGroupedBackgroundColor resolvedColorWithTraitCollection:t]; return [UIColor colorWithWhite:1 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.05 : 0.28]; }); }
+ (UIColor *)textColor { return UIColor.labelColor; }
+ (UIColor *)secondaryTextColor { return RHColor(^UIColor *(UITraitCollection *t) { BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark; return [UIColor colorWithRed:(dark ? 235 : 60)/255.0 green:(dark ? 235 : 60)/255.0 blue:(dark ? 245 : 67)/255.0 alpha:dark ? 0.62 : 0.78]; }); }
+ (UIColor *)tertiaryTextColor { return RHColor(^UIColor *(UITraitCollection *t) { BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark; return [UIColor colorWithRed:(dark ? 235 : 60)/255.0 green:(dark ? 235 : 60)/255.0 blue:(dark ? 245 : 67)/255.0 alpha:dark ? 0.30 : 0.39]; }); }
+ (UIColor *)accentColor { return UIColor.systemBlueColor; }
+ (UIColor *)accentFillColor { return RHColor(^UIColor *(UITraitCollection *t) { return [[UIColor.systemBlueColor resolvedColorWithTraitCollection:t] colorWithAlphaComponent:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.24 : 0.14]; }); }
+ (UIColor *)onAccentColor { return UIColor.whiteColor; }
+ (UIColor *)inputFillColor { return RHColor(^UIColor *(UITraitCollection *t) { return [UIColor colorWithWhite:0 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.22 : 0.05]; }); }
+ (UIColor *)warningColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0xF2C066 : 0x8F5600); }); }
+ (UIColor *)dangerColor { return [UIColor colorWithRed:255/255.0 green:107/255.0 blue:99/255.0 alpha:1]; }
+ (UIColor *)okColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x5EE0A8 : 0x1E8E5A); }); }
+ (UIColor *)separatorColor { return UIColor.separatorColor; }
+ (UIColor *)fieldColor { return self.inputFillColor; }
+ (UIColor *)edgeTopColor { return RHColor(^UIColor *(UITraitCollection *t) { return [UIColor colorWithWhite:1 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.30 : 0.85]; }); }
+ (UIColor *)edgeBottomColor { return RHColor(^UIColor *(UITraitCollection *t) { return [UIColor colorWithWhite:1 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.06 : 0.30]; }); }

+ (void)styleSearchBar:(UISearchBar *)searchBar {
    if (!searchBar) return;
    UISearchTextField *field = searchBar.searchTextField;
    RHGlassView *glass = objc_getAssociatedObject(field, @selector(styleSearchBar:));
    if (!glass) {
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.opaque = NO;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(36, 36) format:format];
        UIImage *transparent = [[renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            CGContextClearRect(context.CGContext, CGRectMake(0, 0, 36, 36));
        }] resizableImageWithCapInsets:UIEdgeInsetsMake(17, 17, 17, 17)];
        [searchBar setSearchFieldBackgroundImage:transparent forState:UIControlStateNormal];
        glass = [[RHGlassView alloc] initWithLevel:RHGlassLevelLight];
        glass.cornerRadius = 18;
        glass.userInteractionEnabled = NO;
        glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [field insertSubview:glass atIndex:0];
        objc_setAssociatedObject(field, @selector(styleSearchBar:), glass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        searchBar.preservesSuperviewLayoutMargins = NO;
        searchBar.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, self.insetGroupedHorizontalInset, 0, self.insetGroupedHorizontalInset);
        searchBar.tintColor = self.accentColor;
        field.backgroundColor = UIColor.clearColor;
        field.layer.cornerRadius = 18;
        field.layer.cornerCurve = kCACornerCurveContinuous;
        field.clipsToBounds = YES;
        field.textColor = self.textColor;
        field.tintColor = self.accentColor;
        field.leftView.tintColor = self.secondaryTextColor;
        if ([field.leftView isKindOfClass:UIImageView.class]) {
            UIImageView *icon = (UIImageView *)field.leftView;
            icon.image = [icon.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }
    }
    NSString *placeholder = searchBar.placeholder ?: @"";
    if (![field.attributedPlaceholder.string isEqualToString:placeholder] || !field.attributedPlaceholder.length) {
        field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder attributes:@{NSForegroundColorAttributeName:self.secondaryTextColor}];
    }
    CGFloat radius = CGRectGetHeight(field.bounds) / 2.0;
    if (radius > 0 && fabs(field.layer.cornerRadius - radius) > 0.5) {
        field.layer.cornerRadius = radius;
        glass.cornerRadius = radius;
    }
    if (!CGRectEqualToRect(glass.frame, field.bounds)) glass.frame = field.bounds;
}

+ (NSArray<UIColor *> *)rainbowColors {
    return @[RHHexColor(0x5BE37D), RHHexColor(0xF5E35B), RHHexColor(0xF0524F), RHHexColor(0xE24FE8), RHHexColor(0x5165F0)];
}

+ (UIFont *)fontOfSize:(CGFloat)size weight:(UIFontWeight)weight textStyle:(UIFontTextStyle)textStyle {
    UIFont *font = [UIFont systemFontOfSize:size weight:weight];
    return [[UIFontMetrics metricsForTextStyle:textStyle] scaledFontForFont:font];
}

+ (UIImage *)tileImageWithSymbol:(NSString *)symbol color:(UIColor *)color size:(CGFloat)size {
    static NSCache<NSArray *, UIImageAsset *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [NSCache new];
        cache.countLimit = 128;
    });

    CGFloat scale = UIScreen.mainScreen.scale;
    UITraitCollection *scaleTraits = [UITraitCollection traitCollectionWithDisplayScale:scale];
    UITraitCollection *currentTraits = [UITraitCollection traitCollectionWithTraitsFromCollections:@[UITraitCollection.currentTraitCollection, scaleTraits]];
    UITraitCollection *lightTraits = [UITraitCollection traitCollectionWithTraitsFromCollections:@[currentTraits, [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight]]];
    UITraitCollection *darkTraits = [UITraitCollection traitCollectionWithTraitsFromCollections:@[currentTraits, [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark]]];
    NSArray<UITraitCollection *> *appearances = @[lightTraits, darkTraits];
    NSArray<UIColor *> *colors = @[RHResolvedColor(color, lightTraits), RHResolvedColor(color, darkTraits)];
    // Theme colors are dynamic and may be newly allocated on each call. Key by
    // both resolved colors so equivalent colors share an appearance-aware asset.
    NSArray *key = @[symbol, colors[0], colors[1], @(size), @(scale)];
    UIImageAsset *asset = [cache objectForKey:key];
    if (asset) return [asset imageWithTraitCollection:currentTraits];

    asset = [[UIImageAsset alloc] init];
    for (NSUInteger index = 0; index < appearances.count; index++) {
        UITraitCollection *traits = appearances[index];
        UIColor *resolved = colors[index];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = scale;
        format.opaque = NO;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:format];
        CGRect rect = CGRectMake(0, 0, size, size);
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.5 weight:UIImageSymbolWeightSemibold scale:UIImageSymbolScaleMedium];
        UIImage *sourceGlyph = [UIImage systemImageNamed:symbol withConfiguration:configuration];
        if (!sourceGlyph) sourceGlyph = [UIImage systemImageNamed:@"doc.fill" withConfiguration:configuration];
        UIImage *glyph = [sourceGlyph imageWithTintColor:resolved renderingMode:UIImageRenderingModeAlwaysOriginal];
        CGSize glyphSize = glyph.size;
        CGFloat fit = MIN(1.0, MIN(size * 0.56 / MAX(glyphSize.width, 0.01), size * 0.56 / MAX(glyphSize.height, 0.01)));
        CGSize drawSize = CGSizeMake(glyphSize.width * fit, glyphSize.height * fit);
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[resolved colorWithAlphaComponent:0.16] setFill];
            [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:size * 0.27] fill];
            [resolved setFill];
            [glyph drawInRect:CGRectMake((size - drawSize.width) / 2, (size - drawSize.height) / 2, drawSize.width, drawSize.height) blendMode:kCGBlendModeNormal alpha:1.0];
        }];
        if (image) [asset registerImage:image withTraitCollection:traits];
    }
    [cache setObject:asset forKey:key];
    UIImage *result = [asset imageWithTraitCollection:currentTraits];
    return result ?: [UIImage new];
}

+ (void)updateNavigationBarOfController:(UIViewController *)controller scrollView:(UIScrollView *)scrollView {
    if (!controller || !scrollView) return;
    BOOL scrolled = scrollView.contentOffset.y > -scrollView.adjustedContentInset.top + 0.5;
    UINavigationItem *item = controller.navigationItem;
    UINavigationBar *bar = controller.navigationController.navigationBar;
    UINavigationBarAppearance *frosted = bar.standardAppearance ?: [UINavigationBar appearance].standardAppearance;
    UINavigationBarAppearance *target = scrolled ? frosted : nil; // nil falls back to the transparent scroll-edge look
    if (item.scrollEdgeAppearance == target) return;
    item.scrollEdgeAppearance = target;
    if (@available(iOS 15.0, *)) item.compactScrollEdgeAppearance = target;
}

+ (void)installAppearanceOnWindow:(UIWindow *)window {
    window.tintColor = self.accentColor;
    window.backgroundColor = self.baseColor;

    UINavigationBarAppearance *navigation = [UINavigationBarAppearance new];
    [navigation configureWithDefaultBackground];
    navigation.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    navigation.backgroundColor = UIColor.clearColor;
    navigation.shadowColor = UIColor.clearColor;
    navigation.titleTextAttributes = @{NSForegroundColorAttributeName: self.textColor};
    navigation.largeTitleTextAttributes = @{NSForegroundColorAttributeName: self.textColor, NSFontAttributeName: [self fontOfSize:34 weight:UIFontWeightBold textStyle:UIFontTextStyleLargeTitle]};
    // At the top the bar is transparent; once content scrolls under it, it turns frosted
    // (driven manually by +updateNavigationBarOfController:scrollView:).
    UINavigationBarAppearance *scrollEdge = [UINavigationBarAppearance new];
    [scrollEdge configureWithTransparentBackground];
    scrollEdge.titleTextAttributes = navigation.titleTextAttributes;
    scrollEdge.largeTitleTextAttributes = navigation.largeTitleTextAttributes;
    UINavigationBar *navigationBar = [UINavigationBar appearance];
    navigationBar.standardAppearance = navigation;
    navigationBar.scrollEdgeAppearance = scrollEdge;
    navigationBar.compactAppearance = navigation;
    if (@available(iOS 15.0, *)) navigationBar.compactScrollEdgeAppearance = scrollEdge;
    navigationBar.tintColor = self.accentColor;
    navigationBar.prefersLargeTitles = YES;

    UITabBarAppearance *tab = [UITabBarAppearance new];
    [tab configureWithTransparentBackground];
    tab.backgroundEffect = nil;
    tab.backgroundColor = UIColor.clearColor;
    tab.shadowColor = UIColor.clearColor;
    for (UITabBarItemAppearance *item in @[tab.stackedLayoutAppearance, tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance]) {
        item.normal.iconColor = self.tertiaryTextColor;
        item.normal.titleTextAttributes = @{NSForegroundColorAttributeName: self.tertiaryTextColor};
        item.selected.iconColor = self.accentColor;
        item.selected.titleTextAttributes = @{NSForegroundColorAttributeName: self.accentColor};
    }
    UITabBar *tabBar = [UITabBar appearance];
    tabBar.standardAppearance = tab;
    if (@available(iOS 15.0, *)) tabBar.scrollEdgeAppearance = tab;
    tabBar.tintColor = self.accentColor;
    tabBar.unselectedItemTintColor = self.tertiaryTextColor;

    [UISwitch appearance].onTintColor = self.accentColor;
    [UITableView appearance].backgroundColor = [UIColor clearColor];
    [UITableViewCell appearance].backgroundColor = self.cardColor;
    [UITableView appearance].separatorColor = self.separatorColor;
}

@end

@implementation RHPageSubtitleView

- (instancetype)initWithSymbol:(NSString *)symbol {
    if ((self = [super initWithFrame:CGRectZero])) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:11 weight:UIImageSymbolWeightRegular];
        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol withConfiguration:configuration]];
        icon.translatesAutoresizingMaskIntoConstraints = NO;
        icon.tintColor = RHTheme.secondaryTextColor;
        icon.contentMode = UIViewContentModeCenter;
        _textLabel = [UILabel new];
        _textLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _textLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleFootnote];
        _textLabel.textColor = RHTheme.secondaryTextColor;
        _textLabel.adjustsFontForContentSizeCategory = YES;
        [self addSubview:icon];
        [self addSubview:_textLabel];
        [NSLayoutConstraint activateConstraints:@[
            [icon.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [icon.centerYAnchor constraintEqualToAnchor:_textLabel.centerYAnchor],
            [icon.widthAnchor constraintEqualToConstant:13],
            [icon.heightAnchor constraintEqualToConstant:13],
            [_textLabel.leadingAnchor constraintEqualToAnchor:icon.trailingAnchor constant:5],
            [_textLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [_textLabel.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_textLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
        ]];
    }
    return self;
}

@end

@interface RHBackdropView ()
@property (nonatomic, strong) CAGradientLayer *baseLayer;
@property (nonatomic, strong) CAGradientLayer *glowLayer;
@property (nonatomic) CGSize layoutSize;
@property (nonatomic) BOOL drifting;
@end

@implementation RHBackdropView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure {
    self.backgroundColor = RHTheme.baseColor;
    self.userInteractionEnabled = NO;
    self.opaque = YES;
    self.baseLayer = [CAGradientLayer layer];
    self.baseLayer.startPoint = CGPointMake(0.13, 0);
    self.baseLayer.endPoint = CGPointMake(0.85, 1);
    self.baseLayer.locations = @[@0, @0.54, @1];
    [self.layer addSublayer:self.baseLayer];
    self.glowLayer = [CAGradientLayer layer];
    self.glowLayer.type = kCAGradientLayerRadial;
    self.glowLayer.startPoint = CGPointMake(0.48, 0.43);
    self.glowLayer.endPoint = CGPointMake(1, 0.96);
    [self.layer addSublayer:self.glowLayer];
    [self updateColors];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(updateDrift) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(stopDrift) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [center addObserver:self selector:@selector(updateDrift) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    if (CGSizeEqualToSize(size, self.layoutSize)) return;
    self.layoutSize = size;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.baseLayer.frame = self.bounds;
    self.glowLayer.frame = CGRectInset(self.bounds, -size.width * 0.11, -size.height * 0.08);
    [CATransaction commit];
}
- (void)updateColors {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    uint32_t light[] = {0xF0F2F7, 0xB9C6D2, 0xCFC8DA};
    uint32_t night[] = {0x131619, 0x383F4B, 0x424050};
    uint32_t *palette = dark ? night : light;
    self.backgroundColor = RHHexColor(palette[0]);
    self.baseLayer.colors = @[(id)RHHexColor(palette[0]).CGColor, (id)RHHexColor(palette[1]).CGColor, (id)RHHexColor(palette[2]).CGColor];
    UIColor *middle = RHHexColor(palette[1]);
    self.glowLayer.colors = @[(id)[middle colorWithAlphaComponent:0.72].CGColor, (id)[middle colorWithAlphaComponent:0].CGColor];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self updateDrift];
}
- (void)updateDrift {
    BOOL wants = self.window != nil && !UIAccessibilityIsReduceMotionEnabled() && UIApplication.sharedApplication.applicationState != UIApplicationStateBackground;
    if (!wants) { [self stopDrift]; return; }
    if (self.drifting && [self.baseLayer animationForKey:@"drift.start"]) return;
    self.drifting = YES;
    NSArray *specs = @[
        @[self.baseLayer, @"startPoint", [NSValue valueWithCGPoint:CGPointMake(0.13, 0)], [NSValue valueWithCGPoint:CGPointMake(0.88, 0.38)], @"drift.start"],
        @[self.baseLayer, @"endPoint", [NSValue valueWithCGPoint:CGPointMake(0.85, 1)], [NSValue valueWithCGPoint:CGPointMake(0.18, 0.94)], @"drift.end"],
        @[self.glowLayer, @"startPoint", [NSValue valueWithCGPoint:CGPointMake(0.48, 0.43)], [NSValue valueWithCGPoint:CGPointMake(0.64, 0.68)], @"drift.start"],
        @[self.glowLayer, @"endPoint", [NSValue valueWithCGPoint:CGPointMake(1, 0.96)], [NSValue valueWithCGPoint:CGPointMake(1.08, 1.11)], @"drift.end"]
    ];
    for (NSArray *spec in specs) {
        CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:spec[1]];
        animation.fromValue = spec[2];
        animation.toValue = spec[3];
        animation.duration = 6;
        animation.autoreverses = YES;
        animation.repeatCount = HUGE_VALF;
        animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        animation.removedOnCompletion = NO;
        [(CALayer *)spec[0] addAnimation:animation forKey:spec[4]];
    }
}
- (void)stopDrift {
    self.drifting = NO;
    for (CALayer *layer in @[self.baseLayer, self.glowLayer]) {
        [layer removeAnimationForKey:@"drift.start"];
        [layer removeAnimationForKey:@"drift.end"];
    }
}
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection { [super traitCollectionDidChange:previousTraitCollection]; if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self updateColors]; }
@end

@interface RHCardView ()
@property (nonatomic, strong) CAGradientLayer *sheenLayer;
@property (nonatomic, strong) CAGradientLayer *borderGradient;
@property (nonatomic, strong) CAShapeLayer *borderMask;
@property (nonatomic, strong) UIView *washView;
@property (nonatomic) CGRect borderLayoutBounds;
@property (nonatomic) CGFloat borderLayoutCornerRadius;
@end

@implementation RHCardView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure {
    _cornerRadius = RHTheme.cardCornerRadius;
    self.backgroundColor = RHTheme.cardColor;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.cornerRadius = _cornerRadius;
    self.layer.masksToBounds = YES;
    self.sheenLayer = [CAGradientLayer layer];
    self.sheenLayer.startPoint = CGPointMake(0.5, 0);
    self.sheenLayer.endPoint = CGPointMake(0.5, 1);
    self.sheenLayer.zPosition = -1;
    [self.layer insertSublayer:self.sheenLayer atIndex:0];
    self.washView = [[UIView alloc] initWithFrame:self.bounds];
    self.washView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.washView.userInteractionEnabled = NO;
    [self addSubview:self.washView];
    self.borderGradient = [CAGradientLayer layer];
    self.borderGradient.startPoint = CGPointMake(0.5, 0);
    self.borderGradient.endPoint = CGPointMake(0.5, 1);
    self.borderMask = [CAShapeLayer layer];
    self.borderMask.fillColor = UIColor.clearColor.CGColor;
    self.borderMask.strokeColor = UIColor.blackColor.CGColor;
    self.borderMask.lineWidth = 0.6;
    self.borderGradient.zPosition = 10;
    self.borderGradient.mask = self.borderMask;
    [self.layer addSublayer:self.borderGradient];
    [self updateGlassColors];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateGlassColors) name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateGlassColors) name:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)setCornerRadius:(CGFloat)cornerRadius { if (_cornerRadius == cornerRadius) return; _cornerRadius = cornerRadius; self.layer.cornerRadius = cornerRadius; [self setNeedsLayout]; }
- (void)setBounds:(CGRect)bounds { BOOL changed = !CGSizeEqualToSize(bounds.size, self.bounds.size); [super setBounds:bounds]; if (changed) { [self setNeedsLayout]; [self layoutIfNeeded]; } }
- (void)setFrame:(CGRect)frame { BOOL changed = !CGSizeEqualToSize(frame.size, self.bounds.size); [super setFrame:frame]; if (changed) { [self setNeedsLayout]; [self layoutIfNeeded]; } }
- (void)setWashColor:(UIColor *)washColor { _washColor = washColor; self.washView.backgroundColor = washColor ?: UIColor.clearColor; }
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.layer.cornerRadius != self.cornerRadius) self.layer.cornerRadius = self.cornerRadius;
    self.borderLayoutBounds = self.bounds;
    self.borderLayoutCornerRadius = self.cornerRadius;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.washView.frame = self.bounds;
    self.sheenLayer.frame = self.bounds;
    self.borderGradient.frame = self.bounds;
    self.borderMask.frame = self.bounds;
    self.borderMask.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.3, 0.3) cornerRadius:MAX(0, self.cornerRadius - 0.3)].CGPath;
    [CATransaction commit];
}
- (void)updateGlassColors {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    BOOL solid = UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled();
    self.backgroundColor = RHTheme.cardColor;
    self.sheenLayer.hidden = solid;
    self.sheenLayer.colors = @[(id)[UIColor colorWithWhite:1 alpha:dark ? 0.06 : 0.32].CGColor, (id)[UIColor colorWithWhite:1 alpha:dark ? 0.02 : 0.12].CGColor];
    if (solid) {
        UIColor *line = [[UIColor.labelColor resolvedColorWithTraitCollection:self.traitCollection] colorWithAlphaComponent:0.30];
        self.borderGradient.colors = @[(id)line.CGColor, (id)line.CGColor];
    } else {
        self.borderGradient.colors = @[(id)[RHTheme.edgeTopColor resolvedColorWithTraitCollection:self.traitCollection].CGColor, (id)[RHTheme.edgeBottomColor resolvedColorWithTraitCollection:self.traitCollection].CGColor];
    }
}
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection { [super traitCollectionDidChange:previousTraitCollection]; if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self updateGlassColors]; }
@end

@interface RHListCell ()
@property (nonatomic, strong, readwrite) UIImageView *leadingIconView;
@property (nonatomic, strong, readwrite) UILabel *primaryLabel;
@property (nonatomic, strong, readwrite) UILabel *secondaryLabel;
@property (nonatomic, strong, readwrite) UIView *accessoryContainer;
@property (nonatomic, strong) UIStackView *textStack;
@property (nonatomic, strong) NSLayoutConstraint *accessoryWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *textTrailingToAccessory;
@property (nonatomic, strong) NSLayoutConstraint *textTrailingToContent;
@property (nonatomic, strong) NSLayoutConstraint *minimumHeightConstraint;
@property (nonatomic, strong) UIView *cachedAccessoryView;
@property (nonatomic, strong) NSArray<NSLayoutConstraint *> *accessoryConstraints;
@property (nonatomic, strong) NSLayoutConstraint *iconLeadingConstraint;
@property (nonatomic, strong) NSLayoutConstraint *iconWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *iconHeightConstraint;
@end

@interface RHGroupedCell ()
@property (nonatomic, strong) CAShapeLayer *rh_edgeLayer;
@property (nonatomic) CGRect rh_edgeBounds;
@property (nonatomic) NSInteger rh_edgePosition;
@end

@implementation RHGroupedCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.masksToBounds = YES;
        _rh_edgeLayer = [CAShapeLayer layer];
        _rh_edgeLayer.fillColor = UIColor.clearColor.CGColor;
        _rh_edgeLayer.lineWidth = 0.6;
        _rh_edgeLayer.zPosition = 20;
        _rh_edgePosition = -1;
        [self.layer addSublayer:_rh_edgeLayer];
        [self rh_updateEdgeColor];
    }
    return self;
}

- (void)rh_applyPositionInTableView:(UITableView *)tableView indexPath:(NSIndexPath *)indexPath {
    NSInteger rows = [tableView numberOfRowsInSection:indexPath.section];
    BOOL first = indexPath.row == 0;
    BOOL last = indexPath.row == rows - 1;
    if (self.rh_isFirstInSection == first && self.rh_isLastInSection == last) return;
    self.rh_isFirstInSection = first;
    self.rh_isLastInSection = last;
    [self setNeedsLayout];
}

- (void)updateConfigurationUsingState:(UICellConfigurationState *)state {
    [super updateConfigurationUsingState:state];
    UIBackgroundConfiguration *background = [UIBackgroundConfiguration listGroupedCellConfiguration];
    background.cornerRadius = 0;
    background.backgroundInsets = NSDirectionalEdgeInsetsZero;
    background.visualEffect = nil;
    BOOL pressed = state.isHighlighted || state.isSelected;
    background.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        if (UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled()) {
            UIColor *solid = [UIColor.secondarySystemGroupedBackgroundColor resolvedColorWithTraitCollection:t];
            return pressed ? [UIColor.systemFillColor resolvedColorWithTraitCollection:t] : solid;
        }
        BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark;
        if (pressed) return dark ? [UIColor colorWithWhite:1 alpha:0.183] : [UIColor colorWithWhite:0.763 alpha:0.338];
        return [UIColor colorWithWhite:1 alpha:dark ? 0.05 : 0.28];
    }];
    self.backgroundConfiguration = background;
}

- (void)rh_updateEdgeColor {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    BOOL solid = UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled();
    UIColor *color = solid ? [[UIColor.labelColor resolvedColorWithTraitCollection:self.traitCollection] colorWithAlphaComponent:0.30] : [UIColor colorWithWhite:1 alpha:dark ? 0.16 : 0.60];
    self.rh_edgeLayer.strokeColor = color.CGColor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CACornerMask mask = 0;
    if (self.rh_isFirstInSection) mask |= kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    if (self.rh_isLastInSection) mask |= kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    CGFloat radius = mask ? RHTheme.cardCornerRadius : 0;
    CACornerMask corners = mask ?: (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner);
    if (self.layer.cornerRadius != radius) self.layer.cornerRadius = radius;
    if (self.layer.maskedCorners != corners) self.layer.maskedCorners = corners;
    if (!self.layer.masksToBounds) self.layer.masksToBounds = YES;

    NSInteger position = (self.rh_isFirstInSection ? 1 : 0) | (self.rh_isLastInSection ? 2 : 0);
    if (position == self.rh_edgePosition && CGRectEqualToRect(self.bounds, self.rh_edgeBounds)) return;
    self.rh_edgePosition = position;
    self.rh_edgeBounds = self.bounds;
    CGFloat r = RHTheme.cardCornerRadius;
    CGFloat w = CGRectGetWidth(self.bounds), h = CGRectGetHeight(self.bounds);
    CGFloat inset = 0.3;
    CGFloat cr = MIN(MAX(0, r - inset), MAX(0, MIN(w, h) / 2 - inset));
    CGFloat minX = inset, maxX = w - inset, minY = inset, maxY = h - inset;
    UIBezierPath *edge = [UIBezierPath bezierPath];
    BOOL first = self.rh_isFirstInSection, last = self.rh_isLastInSection;
    if (first && last) {
        edge = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(minX, minY, MAX(0, maxX - minX), MAX(0, maxY - minY)) cornerRadius:cr];
    } else if (first) {
        [edge moveToPoint:CGPointMake(minX, h)];
        [edge addLineToPoint:CGPointMake(minX, minY + cr)];
        [edge addArcWithCenter:CGPointMake(minX + cr, minY + cr) radius:cr startAngle:M_PI endAngle:1.5 * M_PI clockwise:YES];
        [edge addLineToPoint:CGPointMake(maxX - cr, minY)];
        [edge addArcWithCenter:CGPointMake(maxX - cr, minY + cr) radius:cr startAngle:1.5 * M_PI endAngle:0 clockwise:YES];
        [edge addLineToPoint:CGPointMake(maxX, h)];
    } else if (last) {
        [edge moveToPoint:CGPointMake(minX, 0)];
        [edge addLineToPoint:CGPointMake(minX, maxY - cr)];
        [edge addArcWithCenter:CGPointMake(minX + cr, maxY - cr) radius:cr startAngle:M_PI endAngle:0.5 * M_PI clockwise:NO];
        [edge addLineToPoint:CGPointMake(maxX - cr, maxY)];
        [edge addArcWithCenter:CGPointMake(maxX - cr, maxY - cr) radius:cr startAngle:0.5 * M_PI endAngle:0 clockwise:NO];
        [edge addLineToPoint:CGPointMake(maxX, 0)];
    } else {
        [edge moveToPoint:CGPointMake(minX, 0)];
        [edge addLineToPoint:CGPointMake(minX, h)];
        [edge moveToPoint:CGPointMake(maxX, 0)];
        [edge addLineToPoint:CGPointMake(maxX, h)];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.rh_edgeLayer.frame = self.bounds;
    self.rh_edgeLayer.path = edge.CGPath;
    [CATransaction commit];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self rh_updateEdgeColor];
}

@end

@implementation RHListCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier])) {
        self.backgroundColor = UIColor.clearColor;
        self.contentView.backgroundColor = UIColor.clearColor;

        _leadingIconView = [UIImageView new];
        _leadingIconView.translatesAutoresizingMaskIntoConstraints = NO;
        _leadingIconView.contentMode = UIViewContentModeScaleAspectFit;
        _leadingIconView.clipsToBounds = YES;

        _primaryLabel = [UILabel new];
        _primaryLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _primaryLabel.numberOfLines = 1;
        _primaryLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
        _primaryLabel.textColor = RHTheme.textColor;
        _primaryLabel.adjustsFontForContentSizeCategory = YES;

        _secondaryLabel = [UILabel new];
        _secondaryLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _secondaryLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleFootnote];
        _secondaryLabel.textColor = RHTheme.secondaryTextColor;
        _secondaryLabel.numberOfLines = 0;
        _secondaryLabel.adjustsFontForContentSizeCategory = YES;

        _textStack = [[UIStackView alloc] initWithArrangedSubviews:@[_primaryLabel, _secondaryLabel]];
        _textStack.translatesAutoresizingMaskIntoConstraints = NO;
        _textStack.axis = UILayoutConstraintAxisVertical;
        _textStack.alignment = UIStackViewAlignmentFill;
        _textStack.spacing = 2;

        _accessoryContainer = [UIView new];
        _accessoryContainer.translatesAutoresizingMaskIntoConstraints = NO;
        _accessoryContainer.backgroundColor = UIColor.clearColor;
        _accessoryContainer.hidden = YES;
        _accessoryWidthConstraint = [_accessoryContainer.widthAnchor constraintEqualToConstant:0];

        [self.contentView addSubview:_leadingIconView];
        [self.contentView addSubview:_textStack];
        [self.contentView addSubview:_accessoryContainer];

        _textTrailingToAccessory = [_textStack.trailingAnchor constraintEqualToAnchor:_accessoryContainer.leadingAnchor constant:-12];
        _textTrailingToContent = [_textStack.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16];
        _minimumHeightConstraint = [self.contentView.heightAnchor constraintGreaterThanOrEqualToConstant:52];
        _iconLeadingConstraint = [_leadingIconView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16];
        _iconWidthConstraint = [_leadingIconView.widthAnchor constraintEqualToConstant:30];
        _iconHeightConstraint = [_leadingIconView.heightAnchor constraintEqualToConstant:30];

        [NSLayoutConstraint activateConstraints:@[
            _iconLeadingConstraint,
            _iconWidthConstraint,
            _iconHeightConstraint,
            [_leadingIconView.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_leadingIconView.topAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.topAnchor constant:8],
            [_leadingIconView.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-8],
            [_textStack.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:RHTheme.rowTextInset],
            [_textStack.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_textStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.topAnchor constant:10],
            [_textStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-10],
            [_accessoryContainer.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_accessoryContainer.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_accessoryContainer.heightAnchor constraintEqualToConstant:44],
            _accessoryWidthConstraint,
            _minimumHeightConstraint,
            _textTrailingToContent
        ]];
        self.separatorInset = UIEdgeInsetsMake(0, 62, 0, 16);
        self.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);
    }
    return self;
}

- (void)setTrailingAccessoryView:(UIView *)view width:(CGFloat)width {
    if (view && view != self.cachedAccessoryView) {
        [NSLayoutConstraint deactivateConstraints:self.accessoryConstraints ?: @[]];
        [self.cachedAccessoryView removeFromSuperview];
        self.cachedAccessoryView = view;
        view.translatesAutoresizingMaskIntoConstraints = NO;
        self.accessoryConstraints = @[
            [view.centerXAnchor constraintEqualToAnchor:self.accessoryContainer.centerXAnchor],
            [view.centerYAnchor constraintEqualToAnchor:self.accessoryContainer.centerYAnchor],
            [view.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.accessoryContainer.leadingAnchor],
            [view.trailingAnchor constraintLessThanOrEqualToAnchor:self.accessoryContainer.trailingAnchor],
            [view.topAnchor constraintGreaterThanOrEqualToAnchor:self.accessoryContainer.topAnchor],
            [view.bottomAnchor constraintLessThanOrEqualToAnchor:self.accessoryContainer.bottomAnchor]
        ];
    }
    if (!view) {
        // Keep the view and its constraints available for the next reuse.
        [NSLayoutConstraint deactivateConstraints:self.accessoryConstraints ?: @[]];
        [self.cachedAccessoryView removeFromSuperview];
    }
    CGFloat accessoryWidth = view ? MAX(width, 0) : 0;
    if (self.accessoryWidthConstraint.constant != accessoryWidth) self.accessoryWidthConstraint.constant = accessoryWidth;
    self.accessoryContainer.hidden = view == nil;
    if (view) self.textTrailingToContent.active = NO;
    else self.textTrailingToAccessory.active = NO;
    self.textTrailingToContent.active = view == nil;
    self.textTrailingToAccessory.active = view != nil;
    if (view && view.superview != self.accessoryContainer) {
        [self.accessoryContainer addSubview:view];
        [NSLayoutConstraint activateConstraints:self.accessoryConstraints];
    }
}

- (void)setLeadingIconSize:(CGFloat)size leading:(CGFloat)leading cornerRadius:(CGFloat)cornerRadius {
    if (self.iconWidthConstraint.constant != size) self.iconWidthConstraint.constant = size;
    if (self.iconHeightConstraint.constant != size) self.iconHeightConstraint.constant = size;
    if (self.iconLeadingConstraint.constant != leading) self.iconLeadingConstraint.constant = leading;
    self.leadingIconView.layer.cornerRadius = cornerRadius;
    self.leadingIconView.layer.cornerCurve = kCACornerCurveContinuous;
}

- (void)setMinimumContentHeight:(CGFloat)height {
    CGFloat minimumHeight = MAX(height, 0);
    if (self.minimumHeightConstraint.constant != minimumHeight) self.minimumHeightConstraint.constant = minimumHeight;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.leadingIconView.image = nil;
    self.leadingIconView.alpha = 1.0;
    self.primaryLabel.text = nil;
    self.secondaryLabel.text = nil;
    self.secondaryLabel.hidden = NO;
    [self setTrailingAccessoryView:nil width:0];
    [self setMinimumContentHeight:52];
    self.primaryLabel.textColor = RHTheme.textColor;
    self.separatorInset = UIEdgeInsetsMake(0, 62, 0, 16);
}

@end

@interface RHRingView ()
@property (nonatomic, strong) CAGradientLayer *ringGradient;
@property (nonatomic, strong) CAShapeLayer *ringMask;
@property (nonatomic, strong, readwrite) UILabel *valueLabel;
@property (nonatomic, strong, readwrite) UILabel *unitLabel;
@end

@implementation RHRingView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure {
    self.backgroundColor = UIColor.clearColor; self.ringGradient = [CAGradientLayer layer]; self.ringGradient.type = kCAGradientLayerConic; self.ringGradient.startPoint = CGPointMake(0.5, 0.5); self.ringGradient.endPoint = CGPointMake(0.5, 0); NSMutableArray *colors = [[RHTheme rainbowColors] mutableCopy]; [colors addObject:colors.firstObject]; NSMutableArray *cgColors = [NSMutableArray array]; for (UIColor *color in colors) [cgColors addObject:(id)color.CGColor]; self.ringGradient.colors = cgColors; NSMutableArray *locations = [NSMutableArray array]; for (NSUInteger i = 0; i < cgColors.count; i++) [locations addObject:@((CGFloat)i / (cgColors.count - 1))]; self.ringGradient.locations = locations; self.ringMask = [CAShapeLayer layer]; self.ringMask.fillColor = UIColor.clearColor.CGColor; self.ringMask.strokeColor = UIColor.blackColor.CGColor; self.ringMask.lineWidth = 6; self.ringGradient.mask = self.ringMask; [self.layer addSublayer:self.ringGradient];
    self.valueLabel = [UILabel new]; self.valueLabel.font = [RHTheme fontOfSize:20 weight:UIFontWeightBold textStyle:UIFontTextStyleHeadline]; self.valueLabel.textColor = RHTheme.textColor; self.valueLabel.textAlignment = NSTextAlignmentCenter; self.valueLabel.adjustsFontForContentSizeCategory = YES; self.unitLabel = [UILabel new]; self.unitLabel.font = [RHTheme fontOfSize:11 weight:UIFontWeightRegular textStyle:UIFontTextStyleCaption2]; self.unitLabel.textColor = RHTheme.secondaryTextColor; self.unitLabel.textAlignment = NSTextAlignmentCenter; self.unitLabel.adjustsFontForContentSizeCategory = YES; self.valueLabel.translatesAutoresizingMaskIntoConstraints = NO; self.unitLabel.translatesAutoresizingMaskIntoConstraints = NO; [self addSubview:self.valueLabel]; [self addSubview:self.unitLabel]; [NSLayoutConstraint activateConstraints:@[[self.valueLabel.centerXAnchor constraintEqualToAnchor:self.centerXAnchor], [self.valueLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor constant:-7], [self.unitLabel.centerXAnchor constraintEqualToAnchor:self.centerXAnchor], [self.unitLabel.topAnchor constraintEqualToAnchor:self.valueLabel.bottomAnchor constant:0]]];
}
- (void)layoutSubviews { [super layoutSubviews]; if (self.ringMask.path && CGRectEqualToRect(self.ringGradient.frame, self.bounds)) return; self.ringGradient.frame = self.bounds; CGFloat radius = MAX(0, MIN(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds)) / 2 - 3); self.ringMask.frame = self.bounds; self.ringMask.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds)) radius:radius startAngle:-M_PI_2 endAngle:(M_PI * 3) / 2 clockwise:YES].CGPath; }
@end

@interface RHLiquidDockItem : UIView
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, copy) void (^activate)(void);
- (instancetype)initWithTabBarItem:(UITabBarItem *)tabBarItem;
- (void)markOn:(BOOL)on selected:(BOOL)selected;
@end

@implementation RHLiquidDockItem

- (instancetype)initWithTabBarItem:(UITabBarItem *)tabBarItem {
    if ((self = [super initWithFrame:CGRectZero])) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightSemibold];
        UIImage *symbol = [tabBarItem.image imageByApplyingSymbolConfiguration:configuration];
        self.iconView = [[UIImageView alloc] initWithImage:[symbol imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
        self.iconView.translatesAutoresizingMaskIntoConstraints = NO;
        self.iconView.contentMode = UIViewContentModeCenter;

        self.titleLabel = [UILabel new];
        self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        self.titleLabel.text = tabBarItem.title ?: @"";
        self.titleLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.adjustsFontForContentSizeCategory = NO;

        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.iconView]];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.axis = UILayoutConstraintAxisVertical;
        stack.spacing = 2;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.userInteractionEnabled = NO;
        [self addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [stack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [self.iconView.widthAnchor constraintEqualToConstant:24],
            [self.iconView.heightAnchor constraintEqualToConstant:24]
        ]];
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = tabBarItem.title ?: @"";
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (void)markOn:(BOOL)on selected:(BOOL)selected {
    self.iconView.tintColor = on ? RHTheme.accentColor : UIColor.secondaryLabelColor;
    self.titleLabel.textColor = on ? RHTheme.textColor : RHTheme.secondaryTextColor;
    self.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
}

- (BOOL)accessibilityActivate {
    if (self.activate) self.activate();
    return YES;
}

@end

static const CGFloat RHLiquidDockHeight = 56;
static const CGFloat RHLiquidDockBottomGap = 4;
static const CGFloat RHLiquidDockInset = 5;
static const CGFloat RHLiquidDockOverlap = -4;
static const CGFloat RHLiquidDockItemWidth = 64;

@interface RHLiquidDock : UIView
@property (nonatomic, copy) void (^onSelect)(NSUInteger index);
@property (nonatomic, readonly) NSUInteger selectedIndex;
- (instancetype)initWithTabBarItems:(NSArray<UITabBarItem *> *)tabBarItems selectedIndex:(NSUInteger)selectedIndex;
- (void)selectIndex:(NSUInteger)index animated:(BOOL)animated;
@end

@interface RHLiquidDock ()
@property (nonatomic) NSUInteger selectedIndex;
@property (nonatomic, strong) RHGlassView *glassView;
@property (nonatomic, strong) UIView *lensView;
@property (nonatomic, strong) NSMutableArray<RHLiquidDockItem *> *items;
@property (nonatomic, strong) UISelectionFeedbackGenerator *selectionFeedback;
@property (nonatomic, strong) UITouch *trackingTouch;
@property (nonatomic) CGFloat touchStartX;
@property (nonatomic) CGFloat slotStartX;
@property (nonatomic) BOOL tracking;
@property (nonatomic) BOOL lifted;
@property (nonatomic) BOOL moved;
@property (nonatomic) NSUInteger highlightedIndex;
@property (nonatomic) BOOL hasHighlightedIndex;
@property (nonatomic) NSUInteger pendingSelection;
@property (nonatomic) BOOL hasPendingSelection;
@property (nonatomic) CGSize lastLensSize;
@end

@implementation RHLiquidDock

- (instancetype)initWithTabBarItems:(NSArray<UITabBarItem *> *)tabBarItems selectedIndex:(NSUInteger)selectedIndex {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.multipleTouchEnabled = NO;
        self.backgroundColor = UIColor.clearColor;
        self.items = [NSMutableArray array];
        self.selectionFeedback = [UISelectionFeedbackGenerator new];
        self.selectedIndex = selectedIndex;

        self.glassView = [[RHGlassView alloc] initWithLevel:RHGlassLevelFloating];
        self.glassView.cornerRadius = -1;
        self.glassView.userInteractionEnabled = NO;
        self.glassView.frame = self.bounds;
        self.glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:self.glassView];
        self.lensView = [UIView new];
        self.lensView.userInteractionEnabled = NO;
        self.lensView.backgroundColor = RHTheme.accentFillColor;
        self.lensView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:self.lensView];
        for (NSUInteger index = 0; index < tabBarItems.count; index++) {
            RHLiquidDockItem *item = [[RHLiquidDockItem alloc] initWithTabBarItem:tabBarItems[index]];
            __weak typeof(self) weakSelf = self;
            item.activate = ^{ [weakSelf commitIndex:index stretch:YES haptic:YES]; };
            [self.items addObject:item];
            [self addSubview:item];
        }
        [self remark];
    }
    return self;
}

- (BOOL)reduceMotion {
    return UIAccessibilityIsReduceMotionEnabled();
}

- (CGFloat)step {
    return MAX(0, (CGRectGetWidth(self.bounds) - RHLiquidDockInset * 2 - RHLiquidDockOverlap) / MAX((CGFloat)self.items.count, 1));
}

- (CGSize)lensSize {
    return CGSizeMake(self.step + RHLiquidDockOverlap, MAX(0, CGRectGetHeight(self.bounds) - RHLiquidDockInset * 2));
}

- (CGFloat)firstX {
    return RHLiquidDockInset + self.lensSize.width / 2;
}

- (CGFloat)lastX {
    return CGRectGetWidth(self.bounds) - self.firstX;
}

- (CGFloat)centerXForIndex:(NSUInteger)index {
    return self.firstX + (CGFloat)index * self.step;
}

- (NSUInteger)nearestIndexForX:(CGFloat)x {
    if (self.items.count == 0 || self.step <= 0 || !isfinite(x)) return self.selectedIndex;
    CGFloat raw = round((x - self.firstX) / self.step);
    return (NSUInteger)MIN(MAX(0, raw), (CGFloat)(self.items.count - 1));
}

- (CGFloat)trackingCenterForFingerX:(CGFloat)fingerX {
    CGFloat travel = MIN(1, fabs(fingerX - self.touchStartX) / 204);
    CGFloat grab = (self.slotStartX - self.touchStartX) * (0.525 + 1.104 * travel);
    CGFloat outset = 4;
    return MIN(self.lastX + outset, MAX(self.firstX - outset, fingerX + grab));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.glassView.frame = self.bounds;

    CGSize size = self.lensSize;
    self.lensView.layer.cornerRadius = size.height / 2;
    for (NSUInteger index = 0; index < self.items.count; index++) {
        RHLiquidDockItem *item = self.items[index];
        item.bounds = CGRectMake(0, 0, self.step, size.height);
        item.center = CGPointMake([self centerXForIndex:index], CGRectGetMidY(self.bounds));
    }
    if (self.items.count == 0 || self.trackingTouch || CGSizeEqualToSize(size, self.lastLensSize)) return;
    self.lastLensSize = size;
    [self.lensView.layer removeAllAnimations];
    self.lensView.bounds = (CGRect){CGPointZero, size};
    self.lensView.center = CGPointMake([self centerXForIndex:self.selectedIndex], CGRectGetMidY(self.bounds));
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (!self.userInteractionEnabled || self.hidden || self.alpha <= 0.01 || ![self pointInside:point withEvent:event]) return nil;
    return self;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.trackingTouch || self.items.count == 0) return;
    UITouch *touch = touches.anyObject;
    if (!touch) return;
    self.trackingTouch = touch;
    CGFloat x = [touch locationInView:self].x;
    NSUInteger index = [self nearestIndexForX:x];
    self.touchStartX = x;
    self.slotStartX = [self centerXForIndex:index];
    self.tracking = NO;
    self.moved = NO;
    [self setHighlightedIndex:index haptic:NO];
    if (index == self.selectedIndex) [self beginTracking];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(holdFired) object:nil];
    [self performSelector:@selector(holdFired) withObject:nil afterDelay:0.12];
}

- (void)holdFired {
    if (!self.trackingTouch || self.tracking) return;
    [self beginTracking];
    CGFloat target = self.slotStartX;
    if (self.reduceMotion) {
        self.lensView.center = CGPointMake(target, CGRectGetMidY(self.bounds));
    } else {
        [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.76 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
            self.lensView.center = CGPointMake(target, CGRectGetMidY(self.bounds));
        } completion:nil];
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = self.trackingTouch;
    if (!touch || ![touches containsObject:touch]) return;
    CGFloat x = [touch locationInView:self].x;
    if (fabs(x - self.touchStartX) >= 4) self.moved = YES;
    if (!self.tracking && self.moved) [self beginTracking];
    if (!self.tracking) return;
    [self setHighlightedIndex:[self nearestIndexForX:x] haptic:YES];
    [self.lensView.layer removeAllAnimations];
    CGFloat center = self.reduceMotion ? [self centerXForIndex:[self nearestIndexForX:x]] : [self trackingCenterForFingerX:x];
    self.lensView.center = CGPointMake(center, CGRectGetMidY(self.bounds));
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = self.trackingTouch;
    if (!touch || ![touches containsObject:touch]) return;
    NSUInteger index = [self nearestIndexForX:[touch locationInView:self].x];
    BOOL dragged = self.moved;
    [self endTouch];
    [self commitIndex:index stretch:!dragged haptic:!dragged];
    [self applyPendingSelection];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = self.trackingTouch;
    if (!touch || ![touches containsObject:touch]) return;
    [self endTouch];
    [self settleToIndex:self.selectedIndex stretch:NO];
    [self applyPendingSelection];
}

- (void)beginTracking {
    if (self.tracking) return;
    self.tracking = YES;
    [self setLifted:YES];
}

- (void)endTouch {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(holdFired) object:nil];
    self.trackingTouch = nil;
    self.tracking = NO;
    self.hasHighlightedIndex = NO;
    [self setLifted:NO];
    [self remark];
}

- (void)applyPendingSelection {
    if (!self.hasPendingSelection) return;
    NSUInteger index = self.pendingSelection;
    self.hasPendingSelection = NO;
    [self selectIndex:index animated:YES];
}

- (void)setHighlightedIndex:(NSUInteger)index haptic:(BOOL)haptic {
    if (self.hasHighlightedIndex && self.highlightedIndex == index) return;
    BOOL hadHighlight = self.hasHighlightedIndex;
    self.highlightedIndex = index;
    self.hasHighlightedIndex = YES;
    if (haptic && hadHighlight) {
        [self.selectionFeedback prepare];
        [self.selectionFeedback selectionChanged];
    }
    [self remark];
}

- (void)setLifted:(BOOL)lifted {
    if (self.lifted == lifted) return;
    _lifted = lifted;
    void (^changes)(void) = ^{
        CGFloat scale = lifted && !self.reduceMotion ? 1.08 : 1;
        self.lensView.transform = CGAffineTransformMakeScale(scale, scale);
        self.lensView.alpha = lifted ? 0.82 : 1;
        for (NSUInteger index = 0; index < self.items.count; index++) {
            BOOL grow = lifted && !self.reduceMotion && self.hasHighlightedIndex && index == self.highlightedIndex;
            self.items[index].iconView.transform = grow ? CGAffineTransformMakeScale(1.16, 1.16) : CGAffineTransformIdentity;
        }
    };
    if (self.reduceMotion) {
        changes();
    } else {
        [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:changes completion:nil];
    }
}

- (void)remark {
    NSUInteger on = self.hasHighlightedIndex ? self.highlightedIndex : self.selectedIndex;
    for (NSUInteger index = 0; index < self.items.count; index++) {
        RHLiquidDockItem *item = self.items[index];
        [item markOn:index == on selected:index == self.selectedIndex];
        if (self.lifted) {
            BOOL grow = !self.reduceMotion && index == on;
            void (^change)(void) = ^{ item.iconView.transform = grow ? CGAffineTransformMakeScale(1.16, 1.16) : CGAffineTransformIdentity; };
            if (self.reduceMotion) change();
            else [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:change completion:nil];
        }
    }
}

- (void)commitIndex:(NSUInteger)index stretch:(BOOL)stretch haptic:(BOOL)haptic {
    if (index >= self.items.count) return;
    BOOL changed = index != self.selectedIndex;
    self.selectedIndex = index;
    [self remark];
    [self settleToIndex:index stretch:stretch && changed];
    if (changed) {
        if (haptic) {
            [self.selectionFeedback prepare];
            [self.selectionFeedback selectionChanged];
        }
        if (self.onSelect) self.onSelect(index);
    }
}

- (void)selectIndex:(NSUInteger)index animated:(BOOL)animated {
    if (index >= self.items.count || index == self.selectedIndex) return;
    if (self.trackingTouch) {
        self.pendingSelection = index;
        self.hasPendingSelection = YES;
        return;
    }
    self.selectedIndex = index;
    [self remark];
    if (animated && self.window && !self.reduceMotion) [self settleToIndex:index stretch:YES];
    else [self setNeedsLayout];
}

- (void)settleToIndex:(NSUInteger)index stretch:(BOOL)stretch {
    CGFloat target = [self centerXForIndex:index];
    if (!self.window || self.reduceMotion) {
        self.lensView.center = CGPointMake(target, CGRectGetMidY(self.bounds));
        return;
    }
    [UIView animateWithDuration:0.52 delay:0 usingSpringWithDamping:0.74 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        self.lensView.center = CGPointMake(target, CGRectGetMidY(self.bounds));
    } completion:nil];
    if (!stretch) return;
    CGSize rest = self.lensSize;
    [UIView animateKeyframesWithDuration:0.42 delay:0 options:UIViewKeyframeAnimationOptionBeginFromCurrentState | UIViewKeyframeAnimationOptionAllowUserInteraction animations:^{
        [UIView addKeyframeWithRelativeStartTime:0 relativeDuration:0.45 animations:^{
            self.lensView.bounds = CGRectMake(0, 0, rest.width + 18, rest.height - 2);
            [self.lensView setNeedsLayout];
            [self.lensView layoutIfNeeded];
        }];
        [UIView addKeyframeWithRelativeStartTime:0.45 relativeDuration:0.55 animations:^{
            self.lensView.bounds = CGRectMake(0, 0, rest.width, rest.height);
            [self.lensView setNeedsLayout];
            [self.lensView layoutIfNeeded];
        }];
    } completion:nil];
}

@end

@interface RHFloatingTabBarController () <UITabBarControllerDelegate>
@property (nonatomic, strong) RHLiquidDock *liquidDock;
@property (nonatomic, strong) NSMapTable<UIViewController *, NSValue *> *originalInsets;
@property (nonatomic, strong) NSLayoutConstraint *dockWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *dockPreferredWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *dockBottomConstraint;
@end

@implementation RHFloatingTabBarController

- (instancetype)init {
    if ((self = [super init])) {
        _originalInsets = [NSMapTable strongToStrongObjectsMapTable];
        self.delegate = self;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tabBar.hidden = YES;
    self.tabBar.backgroundColor = UIColor.clearColor;
    [self buildLiquidDock];
}

- (void)buildLiquidDock {
    [self.liquidDock removeFromSuperview];
    self.liquidDock = [[RHLiquidDock alloc] initWithTabBarItems:[self tabBarItems] selectedIndex:self.selectedIndex];
    __weak typeof(self) weakSelf = self;
    self.liquidDock.onSelect = ^(NSUInteger index) { weakSelf.selectedIndex = index; };
    [self.view addSubview:self.liquidDock];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    NSUInteger count = MAX((NSUInteger)1, self.viewControllers.count);
    CGFloat compactWidth = RHLiquidDockInset * 2 + count * RHLiquidDockItemWidth + (count - 1) * (-RHLiquidDockOverlap);
    self.dockWidthConstraint = [self.liquidDock.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor constant:-36];
    self.dockPreferredWidthConstraint = [self.liquidDock.widthAnchor constraintEqualToConstant:compactWidth];
    self.dockPreferredWidthConstraint.priority = UILayoutPriorityDefaultHigh;
    self.dockBottomConstraint = [self.liquidDock.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-RHLiquidDockBottomGap];
    [NSLayoutConstraint activateConstraints:@[
        [self.liquidDock.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        self.dockWidthConstraint,
        [self.liquidDock.widthAnchor constraintLessThanOrEqualToConstant:540],
        self.dockPreferredWidthConstraint,
        [self.liquidDock.heightAnchor constraintEqualToConstant:RHLiquidDockHeight],
        self.dockBottomConstraint
    ]];
    [self updateContentInsets];
}

- (NSArray<UITabBarItem *> *)tabBarItems {
    NSMutableArray<UITabBarItem *> *items = [NSMutableArray array];
    for (UIViewController *controller in self.viewControllers ?: @[]) [items addObject:controller.tabBarItem ?: [UITabBarItem new]];
    return items;
}

- (void)updateContentInsets {
    CGFloat reservation = RHLiquidDockHeight + RHLiquidDockBottomGap + 8;
    for (UIViewController *controller in self.viewControllers ?: @[]) {
        NSValue *originalValue = [self.originalInsets objectForKey:controller];
        if (!originalValue) {
            originalValue = [NSValue valueWithUIEdgeInsets:controller.additionalSafeAreaInsets];
            [self.originalInsets setObject:originalValue forKey:controller];
        }
        UIEdgeInsets original = originalValue.UIEdgeInsetsValue;
        UIEdgeInsets updated = original;
        updated.bottom = original.bottom + reservation;
        UIEdgeInsets current = controller.additionalSafeAreaInsets;
        if (fabs(current.top - updated.top) > 0.01 || fabs(current.left - updated.left) > 0.01 ||
            fabs(current.bottom - updated.bottom) > 0.01 || fabs(current.right - updated.right) > 0.01) {
            controller.additionalSafeAreaInsets = updated;
        }
    }
    [self registerSelectedContentScrollView];
}

- (UIScrollView *)firstScrollViewInView:(UIView *)view {
    if ([view isKindOfClass:UIScrollView.class]) return (UIScrollView *)view;
    for (UIView *subview in view.subviews) {
        UIScrollView *scrollView = [self firstScrollViewInView:subview];
        if (scrollView) return scrollView;
    }
    return nil;
}

- (void)registerSelectedContentScrollView {
    UIViewController *selectedController = self.selectedViewController;
    UIViewController *contentController = [selectedController isKindOfClass:UINavigationController.class]
        ? ((UINavigationController *)selectedController).topViewController
        : selectedController;
    if (!contentController.isViewLoaded) return;

    UIScrollView *scrollView = [contentController isKindOfClass:UITableViewController.class]
        ? ((UITableViewController *)contentController).tableView
        : [self firstScrollViewInView:contentController.view];
    if (!scrollView) return;

    [contentController setContentScrollView:scrollView forEdge:NSDirectionalRectEdgeTop];
    if (selectedController != contentController) {
        [selectedController setContentScrollView:scrollView forEdge:NSDirectionalRectEdgeTop];
    }
    [self setContentScrollView:scrollView forEdge:NSDirectionalRectEdgeTop];
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
    [super setSelectedIndex:selectedIndex];
    [self.liquidDock selectIndex:self.selectedIndex animated:YES];
}

- (void)setViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers {
    [super setViewControllers:viewControllers];
    for (UIViewController *controller in viewControllers ?: @[]) {
        if (![self.originalInsets objectForKey:controller]) {
            [self.originalInsets setObject:[NSValue valueWithUIEdgeInsets:controller.additionalSafeAreaInsets] forKey:controller];
        }
    }
    if (self.isViewLoaded) {
        [self buildLiquidDock];
        [self updateContentInsets];
    }
}

- (void)setViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers animated:(BOOL)animated {
    [super setViewControllers:viewControllers animated:animated];
    for (UIViewController *controller in viewControllers ?: @[]) {
        if (![self.originalInsets objectForKey:controller]) {
            [self.originalInsets setObject:[NSValue valueWithUIEdgeInsets:controller.additionalSafeAreaInsets] forKey:controller];
        }
    }
    if (self.isViewLoaded) {
        [self buildLiquidDock];
        [self updateContentInsets];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.tabBar.hidden = YES;
    if (self.liquidDock) [self.view bringSubviewToFront:self.liquidDock];
    self.dockBottomConstraint.constant = -RHLiquidDockBottomGap;
    [self updateContentInsets];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self.liquidDock setNeedsLayout];
}

- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectViewController:(UIViewController *)viewController {
    return YES;
}

- (void)tabBarController:(UITabBarController *)tabBarController didSelectViewController:(UIViewController *)viewController {
    NSUInteger index = [self.viewControllers indexOfObjectIdenticalTo:viewController];
    if (index != NSNotFound) [self.liquidDock selectIndex:index animated:YES];
    [self registerSelectedContentScrollView];
}

@end
