#import "RHTheme.h"

static const CGFloat RHFloatingBarHeight = 60.0;
static const CGFloat RHFloatingBarItemWidth = 68.0;
static const CGFloat RHFloatingBarHorizontalPadding = 5.0;
static const CGFloat RHFloatingBarSelectionInset = 4.0;
static const NSInteger RHFloatingTabIconViewTag = 18504;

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

+ (CGFloat)cardCornerRadius { return 22.0; }
+ (CGFloat)insetGroupedHorizontalInset { return 20.0; }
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
    CGFloat scale = UIScreen.mainScreen.scale;
    NSArray<NSNumber *> *styles = @[@(UIUserInterfaceStyleLight), @(UIUserInterfaceStyleDark)];
    for (NSNumber *styleNumber in styles) {
        UITraitCollection *style = [UITraitCollection traitCollectionWithUserInterfaceStyle:styleNumber.integerValue];
        UITraitCollection *scaleTraits = [UITraitCollection traitCollectionWithDisplayScale:scale];
        UITraitCollection *traits = [UITraitCollection traitCollectionWithTraitsFromCollections:@[style, scaleTraits]];
        UIColor *resolved = RHResolvedColor(color, traits);
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = scale;
        format.opaque = NO;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:format];
        CGRect rect = CGRectMake(0, 0, size, size);
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.5 weight:UIImageSymbolWeightSemibold scale:UIImageSymbolScaleMedium];
        UIImage *glyph = [[UIImage systemImageNamed:symbol withConfiguration:configuration] imageWithTintColor:resolved renderingMode:UIImageRenderingModeAlwaysOriginal];
        CGSize glyphSize = glyph.size;
        CGFloat fit = MIN(1.0, MIN(size * 0.56 / MAX(glyphSize.width, 0.01), size * 0.56 / MAX(glyphSize.height, 0.01)));
        CGSize drawSize = CGSizeMake(glyphSize.width * fit, glyphSize.height * fit);
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[resolved colorWithAlphaComponent:0.16] setFill];
            [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:size * 0.30] fill];
            [resolved setFill];
            [glyph drawInRect:CGRectMake((size - drawSize.width) / 2, (size - drawSize.height) / 2, drawSize.width, drawSize.height) blendMode:kCGBlendModeNormal alpha:1.0];
        }];
        if (image) [asset registerImage:image withTraitCollection:traits];
    }
    UITraitCollection *currentTraits = [UITraitCollection traitCollectionWithTraitsFromCollections:@[UITraitCollection.currentTraitCollection, [UITraitCollection traitCollectionWithDisplayScale:scale]]];
    UIImage *result = [asset imageWithTraitCollection:currentTraits];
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
- (void)configure { self.cornerRadius = RHTheme.cardCornerRadius; self.backgroundColor = RHTheme.cardColor; self.layer.cornerCurve = kCACornerCurveContinuous; self.layer.cornerRadius = self.cornerRadius; self.layer.masksToBounds = YES; self.washView = [[UIView alloc] initWithFrame:self.bounds]; self.washView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; self.washView.userInteractionEnabled = NO; [self addSubview:self.washView]; self.borderGradient = [CAGradientLayer layer]; self.borderGradient.startPoint = CGPointMake(0.5, 0); self.borderGradient.endPoint = CGPointMake(0.5, 1); self.borderMask = [CAShapeLayer layer]; self.borderMask.fillColor = UIColor.clearColor.CGColor; self.borderMask.strokeColor = UIColor.blackColor.CGColor; self.borderMask.lineWidth = 1; self.borderGradient.zPosition = 10; self.borderGradient.mask = self.borderMask; [self.layer addSublayer:self.borderGradient]; [self updateBorderColors]; }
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

@interface RHFloatingTabBarController () <UITabBarControllerDelegate>
@property (nonatomic, strong) UIView *floatingBarContainer;
@property (nonatomic, strong) UIView *floatingBar;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *selectionPill;
@property (nonatomic, strong) UIStackView *buttonStack;
@property (nonatomic, strong) NSMapTable<UIViewController *, NSValue *> *originalInsets;
@property (nonatomic, strong) NSLayoutConstraint *floatingBottomConstraint;
@property (nonatomic, strong) NSLayoutConstraint *floatingWidthConstraint;
@property (nonatomic, strong) UISelectionFeedbackGenerator *selectionFeedback;
@end

@implementation RHFloatingTabBarController

- (instancetype)init {
    if ((self = [super init])) {
        _originalInsets = [NSMapTable strongToStrongObjectsMapTable];
        _selectionFeedback = [UISelectionFeedbackGenerator new];
        self.delegate = self;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tabBar.hidden = YES;
    self.tabBar.backgroundColor = UIColor.clearColor;
    [self buildFloatingBar];
    [self refreshTabButtons];
}

- (void)buildFloatingBar {
    if (self.floatingBar) return;
    self.floatingBarContainer = [UIView new];
    self.floatingBarContainer.translatesAutoresizingMaskIntoConstraints = NO;
    self.floatingBarContainer.backgroundColor = UIColor.clearColor;
    self.floatingBarContainer.layer.masksToBounds = NO;
    self.floatingBarContainer.layer.shadowColor = UIColor.blackColor.CGColor;
    self.floatingBarContainer.layer.shadowOpacity = 0.24;
    self.floatingBarContainer.layer.shadowRadius = 18.0;
    self.floatingBarContainer.layer.shadowOffset = CGSizeMake(0, 8);
    [self.view addSubview:self.floatingBarContainer];

    self.floatingBar = [UIView new];
    self.floatingBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.floatingBar.backgroundColor = UIColor.clearColor;
    self.floatingBar.layer.cornerRadius = RHFloatingBarHeight / 2.0;
    self.floatingBar.layer.cornerCurve = kCACornerCurveContinuous;
    self.floatingBar.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
    self.floatingBar.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor;
    self.floatingBar.layer.masksToBounds = YES;
    [self.floatingBarContainer addSubview:self.floatingBar];

    self.blurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    self.blurView.translatesAutoresizingMaskIntoConstraints = NO;
    self.blurView.userInteractionEnabled = NO;
    self.blurView.layer.cornerRadius = RHFloatingBarHeight / 2.0;
    self.blurView.layer.cornerCurve = kCACornerCurveContinuous;
    self.blurView.clipsToBounds = YES;
    [self.floatingBar addSubview:self.blurView];

    self.selectionPill = [UIView new];
    self.selectionPill.translatesAutoresizingMaskIntoConstraints = YES;
    self.selectionPill.userInteractionEnabled = NO;
    self.selectionPill.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
    self.selectionPill.layer.cornerCurve = kCACornerCurveContinuous;
    [self.floatingBar addSubview:self.selectionPill];

    self.buttonStack = [UIStackView new];
    self.buttonStack.translatesAutoresizingMaskIntoConstraints = NO;
    self.buttonStack.axis = UILayoutConstraintAxisHorizontal;
    self.buttonStack.alignment = UIStackViewAlignmentFill;
    self.buttonStack.distribution = UIStackViewDistributionFillEqually;
    [self.floatingBar addSubview:self.buttonStack];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    self.floatingWidthConstraint = [self.floatingBarContainer.widthAnchor constraintEqualToConstant:2.0 * RHFloatingBarHorizontalPadding + RHFloatingBarItemWidth];
    self.floatingBottomConstraint = [self.floatingBarContainer.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8];
    [NSLayoutConstraint activateConstraints:@[
        [self.floatingBarContainer.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        self.floatingWidthConstraint,
        [self.floatingBarContainer.heightAnchor constraintEqualToConstant:RHFloatingBarHeight],
        self.floatingBottomConstraint,
        [self.floatingBar.leadingAnchor constraintEqualToAnchor:self.floatingBarContainer.leadingAnchor],
        [self.floatingBar.trailingAnchor constraintEqualToAnchor:self.floatingBarContainer.trailingAnchor],
        [self.floatingBar.topAnchor constraintEqualToAnchor:self.floatingBarContainer.topAnchor],
        [self.floatingBar.bottomAnchor constraintEqualToAnchor:self.floatingBarContainer.bottomAnchor],
        [self.blurView.leadingAnchor constraintEqualToAnchor:self.floatingBar.leadingAnchor],
        [self.blurView.trailingAnchor constraintEqualToAnchor:self.floatingBar.trailingAnchor],
        [self.blurView.topAnchor constraintEqualToAnchor:self.floatingBar.topAnchor],
        [self.blurView.bottomAnchor constraintEqualToAnchor:self.floatingBar.bottomAnchor],
        [self.buttonStack.leadingAnchor constraintEqualToAnchor:self.floatingBar.leadingAnchor constant:RHFloatingBarHorizontalPadding],
        [self.buttonStack.trailingAnchor constraintEqualToAnchor:self.floatingBar.trailingAnchor constant:-RHFloatingBarHorizontalPadding],
        [self.buttonStack.topAnchor constraintEqualToAnchor:self.floatingBar.topAnchor],
        [self.buttonStack.bottomAnchor constraintEqualToAnchor:self.floatingBar.bottomAnchor]
    ]];
    [self updateFloatingColors];
}

- (void)refreshTabButtons {
    if (!self.isViewLoaded || !self.buttonStack) return;
    for (UIView *view in self.buttonStack.arrangedSubviews) {
        [self.buttonStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    NSArray<UIViewController *> *controllers = self.viewControllers ?: @[];
    self.floatingWidthConstraint.constant = 2.0 * RHFloatingBarHorizontalPadding + MAX(controllers.count, 1) * RHFloatingBarItemWidth;
    for (NSUInteger index = 0; index < controllers.count; index++) {
        UIViewController *controller = controllers[index];
        if (![self.originalInsets objectForKey:controller]) [self.originalInsets setObject:[NSValue valueWithUIEdgeInsets:controller.additionalSafeAreaInsets] forKey:controller];
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        button.tag = index;
        [button addTarget:self action:@selector(tabButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        NSString *title = controller.tabBarItem.title ?: @"";
        button.accessibilityLabel = title;
        button.accessibilityTraits = UIAccessibilityTraitButton;

        UIImageSymbolConfiguration *symbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:25.0 weight:UIImageSymbolWeightSemibold scale:UIImageSymbolScaleMedium];
        UIImage *tabImage = [controller.tabBarItem.image imageByApplyingSymbolConfiguration:symbolConfiguration];
        UIImageView *icon = [[UIImageView alloc] initWithImage:tabImage];
        icon.translatesAutoresizingMaskIntoConstraints = NO;
        icon.contentMode = UIViewContentModeCenter;
        icon.tintColor = UIColor.clearColor;
        icon.tag = RHFloatingTabIconViewTag;
        icon.image = [tabImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [button addSubview:icon];
        [self.buttonStack addArrangedSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [icon.centerXAnchor constraintEqualToAnchor:button.centerXAnchor],
            [icon.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
            [icon.widthAnchor constraintEqualToConstant:26.0],
            [icon.heightAnchor constraintEqualToConstant:26.0]
        ]];
    }
    [self updateSelectedAppearanceAnimated:NO];
    [self updateContentInsets];
}

- (void)updateSelectedAppearanceAnimated:(BOOL)animated {
    NSUInteger selected = MIN(self.selectedIndex, self.viewControllers.count ? self.viewControllers.count - 1 : 0);
    for (UIButton *button in self.buttonStack.arrangedSubviews) {
        BOOL isSelected = button.tag == selected;
        UIColor *color = isSelected ? RHTheme.accentColor : UIColor.secondaryLabelColor;
        UIImageView *icon = (UIImageView *)[button viewWithTag:RHFloatingTabIconViewTag];
        icon.tintColor = color;
        button.accessibilityTraits = UIAccessibilityTraitButton | (isSelected ? UIAccessibilityTraitSelected : 0);
    }

    if (!self.selectionPill || self.buttonStack.arrangedSubviews.count == 0) {
        self.selectionPill.hidden = YES;
        return;
    }
    UIButton *selectedButton = (UIButton *)self.buttonStack.arrangedSubviews[selected];
    CGRect targetFrame = [selectedButton convertRect:selectedButton.bounds toView:self.floatingBar];
    targetFrame = CGRectInset(targetFrame, RHFloatingBarSelectionInset, RHFloatingBarSelectionInset);
    if (CGRectGetWidth(targetFrame) <= 0 || CGRectGetHeight(targetFrame) <= 0) return;
    self.selectionPill.hidden = NO;
    self.selectionPill.layer.cornerRadius = CGRectGetHeight(targetFrame) / 2.0;
    if (!animated || CGRectEqualToRect(self.selectionPill.frame, CGRectZero)) {
        self.selectionPill.frame = targetFrame;
        return;
    }
    if (CGRectEqualToRect(self.selectionPill.frame, targetFrame)) return;
    [UIView animateWithDuration:0.45 delay:0.0 usingSpringWithDamping:0.8 initialSpringVelocity:0.0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        self.selectionPill.frame = targetFrame;
    } completion:nil];
}

- (void)updateContentInsets {
    CGFloat spacing = [self floatingBottomSpacing];
    CGFloat bottom = RHFloatingBarHeight + spacing;
    for (UIViewController *controller in self.viewControllers) {
        UIEdgeInsets original = [[self.originalInsets objectForKey:controller] UIEdgeInsetsValue];
        UIEdgeInsets updated = original;
        updated.bottom = original.bottom + bottom;
        UIEdgeInsets current = controller.additionalSafeAreaInsets;
        if (fabs(current.top - updated.top) > 0.01 || fabs(current.left - updated.left) > 0.01 ||
            fabs(current.bottom - updated.bottom) > 0.01 || fabs(current.right - updated.right) > 0.01) {
            controller.additionalSafeAreaInsets = updated;
        }
    }
}

- (void)updateFloatingColors {
    self.floatingBar.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor;
    self.floatingBarContainer.layer.shadowColor = UIColor.blackColor.CGColor;
    self.selectionPill.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
}

- (CGFloat)floatingBottomSpacing {
    return self.view.safeAreaInsets.bottom > 0.0 ? 8.0 : 20.0;
}

- (void)tabButtonTapped:(UIButton *)sender {
    NSUInteger index = (NSUInteger)sender.tag;
    if (index == self.selectedIndex && index < self.viewControllers.count) {
        UIViewController *controller = self.viewControllers[index];
        if ([controller isKindOfClass:UINavigationController.class]) [(UINavigationController *)controller popToRootViewControllerAnimated:YES];
        return;
    }
    self.selectedIndex = index;
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
    NSUInteger previousIndex = self.selectedIndex;
    [super setSelectedIndex:selectedIndex];
    BOOL changed = previousIndex != self.selectedIndex;
    [self updateSelectedAppearanceAnimated:changed];
    if (changed && self.selectionFeedback) {
        [self.selectionFeedback prepare];
        [self.selectionFeedback selectionChanged];
    }
}

- (void)setViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers {
    [super setViewControllers:viewControllers];
    [self refreshTabButtons];
}

- (void)setViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers animated:(BOOL)animated {
    [super setViewControllers:viewControllers animated:animated];
    [self refreshTabButtons];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.tabBar.hidden = YES;
    [self.view bringSubviewToFront:self.floatingBarContainer];
    CGFloat spacing = [self floatingBottomSpacing];
    self.floatingBottomConstraint.constant = -spacing;
    self.floatingBar.layer.borderWidth = 1.0 / MAX(self.view.window.screen.scale, UIScreen.mainScreen.scale);
    [self updateContentInsets];
    self.floatingBarContainer.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.floatingBarContainer.bounds cornerRadius:RHFloatingBarHeight / 2.0].CGPath;
    [self updateSelectedAppearanceAnimated:NO];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateFloatingColors];
        [self updateSelectedAppearanceAnimated:NO];
    }
}

- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectViewController:(UIViewController *)viewController {
    return YES;
}

- (void)tabBarController:(UITabBarController *)tabBarController didSelectViewController:(UIViewController *)viewController {
    [self updateSelectedAppearanceAnimated:YES];
}

@end
