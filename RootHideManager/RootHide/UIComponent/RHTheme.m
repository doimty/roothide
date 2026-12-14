#import "RHTheme.h"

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

+ (UIColor *)baseColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x0E1116 : 0xF3F4F8); }); }
+ (UIColor *)cardColor { return RHColor(^UIColor *(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithRed:32/255.0 green:38/255.0 blue:50/255.0 alpha:0.58] : RHHexColor(0xFFFFFF); }); }
+ (UIColor *)textColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0xEEF1F6 : 0x141A26); }); }
+ (UIColor *)secondaryTextColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x9AA3B2 : 0x566072); }); }
+ (UIColor *)tertiaryTextColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x7A8394 : 0x646D80); }); }
+ (UIColor *)accentColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0xA3ADFF : 0x3F4BC4); }); }
+ (UIColor *)accentFillColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x4F5BF0 : 0x4450D6); }); }
+ (UIColor *)warningColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0xF2C066 : 0x8F5600); }); }
+ (UIColor *)warningWashColor { return RHColor(^UIColor *(UITraitCollection *t) { CGFloat a = 0.10; return [UIColor colorWithRed:(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 242 : 196)/255.0 green:(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 192 : 130)/255.0 blue:(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 102 : 20)/255.0 alpha:a]; }); }
+ (UIColor *)dangerColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0xFF7D6E : 0xB3261E); }); }
+ (UIColor *)okColor { return RHColor(^UIColor *(UITraitCollection *t) { return RHHexColor(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0x5EE0A8 : 0x1E8E5A); }); }
+ (UIColor *)separatorColor { return RHColor(^UIColor *(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.07] : RHHexColor(0xE3E6EE); }); }
+ (UIColor *)fieldColor { return RHColor(^UIColor *(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.06] : [UIColor colorWithRed:30/255.0 green:40/255.0 blue:80/255.0 alpha:0.06]; }); }
+ (UIColor *)edgeTopColor { return RHColor(^UIColor *(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.11] : [UIColor colorWithRed:40/255.0 green:50/255.0 blue:90/255.0 alpha:0.12]; }); }
+ (UIColor *)edgeBottomColor { return RHColor(^UIColor *(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.04] : [UIColor colorWithRed:40/255.0 green:50/255.0 blue:90/255.0 alpha:0.06]; }); }

+ (NSArray<UIColor *> *)rainbowColors {
    return @[RHHexColor(0x5BE37D), RHHexColor(0xF5E35B), RHHexColor(0xF0524F), RHHexColor(0xE24FE8), RHHexColor(0x5165F0)];
}

+ (UIFont *)fontOfSize:(CGFloat)size weight:(UIFontWeight)weight textStyle:(UIFontTextStyle)textStyle {
    UIFont *font = [UIFont systemFontOfSize:size weight:weight];
    return [[UIFontMetrics metricsForTextStyle:textStyle] scaledFontForFont:font];
}

+ (UIImage *)tileImageWithSymbol:(NSString *)symbol color:(UIColor *)color size:(CGFloat)size {
    UIImageAsset *asset = [[UIImageAsset alloc] init];
    NSArray<NSNumber *> *styles = @[@(UIUserInterfaceStyleLight), @(UIUserInterfaceStyleDark)];
    for (NSNumber *styleNumber in styles) {
        UITraitCollection *traits = [UITraitCollection traitCollectionWithUserInterfaceStyle:styleNumber.integerValue];
        UIColor *resolved = RHResolvedColor(color, traits);
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, 0);
        CGRect rect = CGRectMake(0, 0, size, size);
        [[resolved colorWithAlphaComponent:0.16] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:size * 0.30] fill];
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.47 weight:UIImageSymbolWeightSemibold];
        UIImage *glyph = [[UIImage systemImageNamed:symbol withConfiguration:configuration] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        glyph = [glyph imageWithTintColor:resolved renderingMode:UIImageRenderingModeAlwaysOriginal];
        CGSize g = glyph.size;
        [glyph drawInRect:CGRectMake((size - g.width) / 2, (size - g.height) / 2, g.width, g.height)];
        UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        if (image) [asset registerImage:image withTraitCollection:traits];
    }
    UIImage *result = [asset imageWithTraitCollection:UITraitCollection.currentTraitCollection];
    return result ?: [UIImage new];
}

+ (void)installAppearanceOnWindow:(UIWindow *)window {
    window.tintColor = self.accentColor;
    window.backgroundColor = self.baseColor;

    UINavigationBarAppearance *navigation = [UINavigationBarAppearance new];
    [navigation configureWithDefaultBackground];
    navigation.backgroundColor = self.cardColor;
    navigation.titleTextAttributes = @{NSForegroundColorAttributeName: self.textColor};
    navigation.largeTitleTextAttributes = @{NSForegroundColorAttributeName: self.textColor, NSFontAttributeName: [self fontOfSize:34 weight:UIFontWeightBold textStyle:UIFontTextStyleLargeTitle]};
    UINavigationBarAppearance *scrollEdge = [UINavigationBarAppearance new];
    [scrollEdge configureWithTransparentBackground];
    scrollEdge.titleTextAttributes = navigation.titleTextAttributes;
    scrollEdge.largeTitleTextAttributes = navigation.largeTitleTextAttributes;
    UINavigationBar *navigationBar = [UINavigationBar appearance];
    navigationBar.standardAppearance = navigation;
    navigationBar.scrollEdgeAppearance = scrollEdge;
    navigationBar.tintColor = self.accentColor;
    navigationBar.prefersLargeTitles = YES;

    UITabBarAppearance *tab = [UITabBarAppearance new];
    [tab configureWithDefaultBackground];
    tab.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    tab.backgroundColor = self.cardColor;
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

    [UISwitch appearance].onTintColor = self.accentFillColor;
    [UITableView appearance].backgroundColor = [UIColor clearColor];
    [UITableViewCell appearance].backgroundColor = self.cardColor;
    [UITableView appearance].separatorColor = self.separatorColor;
}

@end

@interface RHBackdropView ()
@property (nonatomic, strong) NSArray<CAGradientLayer *> *glowLayers;
@end

@implementation RHBackdropView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure {
    self.backgroundColor = RHTheme.baseColor;
    NSMutableArray *layers = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) { CAGradientLayer *layer = [CAGradientLayer layer]; layer.type = kCAGradientLayerRadial; layer.startPoint = CGPointMake(0.5, 0.5); layer.endPoint = CGPointMake(1, 1); layer.locations = @[@0, @1]; [self.layer addSublayer:layer]; [layers addObject:layer]; }
    self.glowLayers = layers; [self updateGlowColors];
}
- (void)layoutSubviews { [super layoutSubviews]; CGFloat w = CGRectGetWidth(self.bounds), h = CGRectGetHeight(self.bounds); CGFloat side = MAX(w, h) * 0.78; CGPoint centers[] = {CGPointMake(w * 0.08, h * 0.08), CGPointMake(w * 0.98, h * 0.52), CGPointMake(w * 0.92, h * 0.96)}; for (NSUInteger i = 0; i < self.glowLayers.count; i++) { CAGradientLayer *layer = self.glowLayers[i]; layer.bounds = CGRectMake(0, 0, side, side); layer.position = centers[i]; } }
- (void)updateGlowColors {
    CGFloat opacities[] = {self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.13 : 0.16, self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.12 : 0.10, self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.12 : 0.10};
    NSArray *colors = @[@0x5BE37D, @0x5165F0, @0xE24FE8];
    for (NSUInteger i = 0; i < self.glowLayers.count; i++) { UIColor *color = RHHexColor([colors[i] unsignedIntValue]); UIColor *glow = [color colorWithAlphaComponent:opacities[i]]; self.glowLayers[i].colors = @[(id)glow.CGColor, (id)[glow colorWithAlphaComponent:0].CGColor]; }
}
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection { [super traitCollectionDidChange:previousTraitCollection]; if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) { self.backgroundColor = RHTheme.baseColor; [self updateGlowColors]; } }
@end

@interface RHCardView ()
@property (nonatomic, strong) CAGradientLayer *borderGradient;
@property (nonatomic, strong) CAShapeLayer *borderMask;
@property (nonatomic, strong) UIView *washView;
@end

@implementation RHCardView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure { self.cornerRadius = 24; self.backgroundColor = RHTheme.cardColor; self.layer.cornerCurve = kCACornerCurveCircular; self.layer.cornerRadius = self.cornerRadius; self.layer.masksToBounds = YES; self.washView = [[UIView alloc] initWithFrame:self.bounds]; self.washView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; self.washView.userInteractionEnabled = NO; [self addSubview:self.washView]; self.borderGradient = [CAGradientLayer layer]; self.borderGradient.startPoint = CGPointMake(0.5, 0); self.borderGradient.endPoint = CGPointMake(0.5, 1); self.borderMask = [CAShapeLayer layer]; self.borderMask.fillColor = UIColor.clearColor.CGColor; self.borderMask.strokeColor = UIColor.blackColor.CGColor; self.borderMask.lineWidth = 1; self.borderGradient.zPosition = 10; self.borderGradient.mask = self.borderMask; [self.layer addSublayer:self.borderGradient]; [self updateBorderColors]; }
- (void)setCornerRadius:(CGFloat)cornerRadius { _cornerRadius = cornerRadius; self.layer.cornerRadius = cornerRadius; [self setNeedsLayout]; }
- (void)setWashColor:(UIColor *)washColor { _washColor = washColor; self.washView.backgroundColor = washColor ?: UIColor.clearColor; }
- (void)layoutSubviews { [super layoutSubviews]; self.borderGradient.frame = self.bounds; CGRect pathRect = CGRectInset(self.bounds, 0.5, 0.5); self.borderMask.frame = self.bounds; self.borderMask.path = [UIBezierPath bezierPathWithRoundedRect:pathRect cornerRadius:MAX(0, self.cornerRadius - 0.5)].CGPath; }
- (void)updateBorderColors { self.borderGradient.colors = @[(id)RHTheme.edgeTopColor.CGColor, (id)RHTheme.edgeBottomColor.CGColor]; }
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection { [super traitCollectionDidChange:previousTraitCollection]; if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) { self.backgroundColor = RHTheme.cardColor; [self updateBorderColors]; } }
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
- (void)layoutSubviews { [super layoutSubviews]; self.ringGradient.frame = self.bounds; CGFloat radius = MAX(0, MIN(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds)) / 2 - 3); self.ringMask.frame = self.bounds; self.ringMask.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds)) radius:radius startAngle:-M_PI_2 endAngle:(M_PI * 3) / 2 clockwise:YES].CGPath; }
@end
