#import "RHTheme.h"
#import <objc/message.h>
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

+ (CGFloat)cardCornerRadius { return 22.0; }
+ (CGFloat)cardContentInset { return 18.0; }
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
            [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:size * 0.30] fill];
            [resolved setFill];
            [glyph drawInRect:CGRectMake((size - drawSize.width) / 2, (size - drawSize.height) / 2, drawSize.width, drawSize.height) blendMode:kCGBlendModeNormal alpha:1.0];
        }];
        if (image) [asset registerImage:image withTraitCollection:traits];
    }
    [cache setObject:asset forKey:key];
    UIImage *result = [asset imageWithTraitCollection:currentTraits];
    return result ?: [UIImage new];
}

+ (void)applyInlineTitle:(NSString *)title toViewController:(UIViewController *)controller {
    controller.title = title; // keeps tab item / back button text
    UINavigationItem *item = controller.navigationItem;
    item.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    item.titleView = [[UIView alloc] initWithFrame:CGRectZero];
    controller.navigationController.navigationBar.prefersLargeTitles = NO;
    UILabel *label = [UILabel new];
    label.text = title;
    label.font = [self fontOfSize:28 weight:UIFontWeightBold textStyle:UIFontTextStyleTitle1];
    label.textColor = self.textColor;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.8;
    [label sizeToFit];
    item.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:label];
    item.leftItemsSupplementBackButton = NO;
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
    navigation.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
    navigation.backgroundColor = [self.cardColor colorWithAlphaComponent:0.6];
    navigation.shadowColor = self.separatorColor;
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
    navigationBar.prefersLargeTitles = NO;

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
@property (nonatomic) CGSize glowLayoutSize;
@end

@implementation RHBackdropView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure {
    self.backgroundColor = RHTheme.baseColor;
    self.userInteractionEnabled = NO;
    self.opaque = YES;
    NSMutableArray *layers = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) { CAGradientLayer *layer = [CAGradientLayer layer]; layer.type = kCAGradientLayerRadial; layer.startPoint = CGPointMake(0.5, 0.5); layer.endPoint = CGPointMake(1, 1); layer.locations = @[@0, @1]; [self.layer addSublayer:layer]; [layers addObject:layer]; }
    self.glowLayers = layers; [self updateGlowColors];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    if (CGSizeEqualToSize(size, self.glowLayoutSize)) return;
    self.glowLayoutSize = size;
    CGFloat w = size.width, h = size.height;
    CGFloat side = MAX(w, h) * 0.78;
    CGPoint centers[] = {CGPointMake(w * 0.08, h * 0.08), CGPointMake(w * 0.98, h * 0.52), CGPointMake(w * 0.92, h * 0.96)};
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSUInteger i = 0; i < self.glowLayers.count; i++) {
        CAGradientLayer *layer = self.glowLayers[i];
        layer.bounds = CGRectMake(0, 0, side, side);
        layer.position = centers[i];
    }
    [CATransaction commit];
}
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
@property (nonatomic) CGRect borderLayoutBounds;
@property (nonatomic) CGFloat borderLayoutCornerRadius;
@end

@implementation RHCardView
- (instancetype)initWithFrame:(CGRect)frame { if ((self = [super initWithFrame:frame])) [self configure]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self configure]; return self; }
- (void)configure { self.cornerRadius = RHTheme.cardCornerRadius; self.backgroundColor = RHTheme.cardColor; self.layer.cornerCurve = kCACornerCurveContinuous; self.layer.cornerRadius = self.cornerRadius; self.layer.masksToBounds = YES; self.washView = [[UIView alloc] initWithFrame:self.bounds]; self.washView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; self.washView.userInteractionEnabled = NO; [self addSubview:self.washView]; self.borderGradient = [CAGradientLayer layer]; self.borderGradient.startPoint = CGPointMake(0.5, 0); self.borderGradient.endPoint = CGPointMake(0.5, 1); self.borderMask = [CAShapeLayer layer]; self.borderMask.fillColor = UIColor.clearColor.CGColor; self.borderMask.strokeColor = UIColor.blackColor.CGColor; self.borderMask.lineWidth = 1; self.borderGradient.zPosition = 10; self.borderGradient.mask = self.borderMask; [self.layer addSublayer:self.borderGradient]; [self updateBorderColors]; }
- (void)setCornerRadius:(CGFloat)cornerRadius { if (_cornerRadius == cornerRadius) return; _cornerRadius = cornerRadius; self.layer.cornerRadius = cornerRadius; [self setNeedsLayout]; }
- (void)setWashColor:(UIColor *)washColor { _washColor = washColor; self.washView.backgroundColor = washColor ?: UIColor.clearColor; }
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.borderMask.path && CGRectEqualToRect(self.bounds, self.borderLayoutBounds) && self.cornerRadius == self.borderLayoutCornerRadius) return;
    self.borderLayoutBounds = self.bounds;
    self.borderLayoutCornerRadius = self.cornerRadius;
    self.borderGradient.frame = self.bounds;
    CGRect pathRect = CGRectInset(self.bounds, 0.5, 0.5);
    self.borderMask.frame = self.bounds;
    self.borderMask.path = [UIBezierPath bezierPathWithRoundedRect:pathRect cornerRadius:MAX(0, self.cornerRadius - 0.5)].CGPath;
}
- (void)updateBorderColors { self.borderGradient.colors = @[(id)RHTheme.edgeTopColor.CGColor, (id)RHTheme.edgeBottomColor.CGColor]; }
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection { [super traitCollectionDidChange:previousTraitCollection]; if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) { self.backgroundColor = RHTheme.cardColor; [self updateBorderColors]; } }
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
@end

@implementation RHGroupedCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.layer.cornerCurve = kCACornerCurveContinuous;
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
    if (state.isHighlighted || state.isSelected) {
        background.backgroundColor = [RHTheme.accentColor colorWithAlphaComponent:0.16];
    } else {
        background.backgroundColor = [RHTheme.cardColor colorWithAlphaComponent:1.0];
    }
    self.backgroundConfiguration = background;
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
    BOOL clips = mask != 0;
    if (self.layer.masksToBounds != clips) self.layer.masksToBounds = clips;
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
        _primaryLabel.adjustsFontForContentSizeCategory = YES;

        _secondaryLabel = [UILabel new];
        _secondaryLabel.translatesAutoresizingMaskIntoConstraints = NO;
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
        _minimumHeightConstraint = [self.contentView.heightAnchor constraintGreaterThanOrEqualToConstant:56];

        [NSLayoutConstraint activateConstraints:@[
            [_leadingIconView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [_leadingIconView.widthAnchor constraintEqualToConstant:32],
            [_leadingIconView.heightAnchor constraintEqualToConstant:32],
            [_leadingIconView.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_leadingIconView.topAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.topAnchor constant:12],
            [_leadingIconView.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-12],
            [_textStack.leadingAnchor constraintEqualToAnchor:_leadingIconView.trailingAnchor constant:14],
            [_textStack.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_textStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.topAnchor constant:12],
            [_textStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-12],
            [_accessoryContainer.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
            [_accessoryContainer.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
            [_accessoryContainer.heightAnchor constraintEqualToConstant:32],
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
    [self setMinimumContentHeight:56];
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

typedef NS_ENUM(NSUInteger, RHLiquidGlassStyle) {
    RHLiquidGlassStyleBar,
    RHLiquidGlassStyleLens
};

static Class RHBackdropLayerClass(void) {
    return NSClassFromString(@"CABackdropLayer");
}

static NSObject *RHMakeCAFilter(NSString *type) {
    Class filterClass = NSClassFromString(@"CAFilter");
    SEL selector = NSSelectorFromString(@"filterWithType:");
    if (!filterClass || ![filterClass respondsToSelector:selector]) return nil;
    id (*sendFilter)(id, SEL, id) = (id (*)(id, SEL, id))objc_msgSend;
    return sendFilter(filterClass, selector, type);
}

static BOOL RHLiquidGlassAvailable(void) {
    return RHBackdropLayerClass() != Nil && RHMakeCAFilter(@"colorSaturate") != nil && RHMakeCAFilter(@"gaussianBlur") != nil;
}

static BOOL RHLiquidGlassPrefersMaterial(void) {
    return NSProcessInfo.processInfo.isLowPowerModeEnabled || UIAccessibilityIsReduceTransparencyEnabled();
}

@interface RHBackdropLayerView : UIView
- (void)applyBlur:(CGFloat)blur saturation:(CGFloat)saturation brightness:(CGFloat)brightness;
@end

@implementation RHBackdropLayerView

+ (Class)layerClass {
    return RHBackdropLayerClass() ?: CALayer.class;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        SEL scaleSelector = NSSelectorFromString(@"setScale:");
        if ([self.layer respondsToSelector:scaleSelector]) [self.layer setValue:@0.5 forKey:@"scale"];
        self.layer.rasterizationScale = 0.5;
    }
    return self;
}

- (void)applyBlur:(CGFloat)blur saturation:(CGFloat)saturation brightness:(CGFloat)brightness {
    NSMutableArray<NSObject *> *filters = [NSMutableArray array];
    NSObject *saturate = RHMakeCAFilter(@"colorSaturate");
    if (saturate) {
        [saturate setValue:@(saturation) forKey:@"inputAmount"];
        [filters addObject:saturate];
    }
    if (brightness != 0) {
        NSObject *brighten = RHMakeCAFilter(@"colorBrightness");
        if (brighten) {
            [brighten setValue:@(brightness) forKey:@"inputAmount"];
            [filters addObject:brighten];
        }
    }
    NSObject *gaussian = RHMakeCAFilter(@"gaussianBlur");
    if (gaussian) {
        [gaussian setValue:@(blur) forKey:@"inputRadius"];
        [gaussian setValue:@YES forKey:@"inputNormalizeEdges"];
        [filters addObject:gaussian];
    }
    [self.layer setValue:filters forKey:@"filters"];
}

@end

@interface RHLiquidGlassView : UIView
- (instancetype)initWithStyle:(RHLiquidGlassStyle)style;
@end

@interface RHLiquidGlassView ()
@property (nonatomic) RHLiquidGlassStyle style;
@property (nonatomic, strong) RHBackdropLayerView *backdropView;
@property (nonatomic, strong) UIVisualEffectView *fallbackView;
@property (nonatomic, strong) CALayer *fillLayer;
@property (nonatomic, strong) CAGradientLayer *sheenLayer;
@property (nonatomic, strong) CALayer *rimLayer;
@end

@implementation RHLiquidGlassView

- (instancetype)initWithStyle:(RHLiquidGlassStyle)style {
    if ((self = [super initWithFrame:CGRectZero])) {
        _style = style;
        self.userInteractionEnabled = NO;
        self.clipsToBounds = YES;
        self.layer.cornerCurve = kCACornerCurveContinuous;

        _fillLayer = [CALayer layer];
        [self.layer addSublayer:_fillLayer];
        _sheenLayer = [CAGradientLayer layer];
        _sheenLayer.startPoint = CGPointMake(0.5, 0);
        _sheenLayer.endPoint = CGPointMake(0.5, 1);
        _sheenLayer.locations = @[@0, @0.55];
        [self.layer addSublayer:_sheenLayer];
        _rimLayer = [CALayer layer];
        _rimLayer.borderWidth = 1;
        [self.layer addSublayer:_rimLayer];

        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(glassSettingsChanged) name:NSProcessInfoPowerStateDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(glassSettingsChanged) name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
        [self rebuildGlass];
    }
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)glassSettingsChanged {
    dispatch_async(dispatch_get_main_queue(), ^{ [self rebuildGlass]; });
}

- (void)rebuildGlass {
    [self.backdropView removeFromSuperview];
    [self.fallbackView removeFromSuperview];
    self.backdropView = nil;
    self.fallbackView = nil;

    if (RHLiquidGlassAvailable() && !RHLiquidGlassPrefersMaterial()) {
        RHBackdropLayerView *backdrop = [[RHBackdropLayerView alloc] initWithFrame:self.bounds];
        if (self.style == RHLiquidGlassStyleBar) {
            [backdrop applyBlur:20 saturation:1.8 brightness:0];
        } else {
            [backdrop applyBlur:2 saturation:1.5 brightness:0.02];
        }
        backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.backdropView = backdrop;
        [self insertSubview:backdrop atIndex:0];
    } else {
        UIBlurEffectStyle material = self.style == RHLiquidGlassStyleLens ? UIBlurEffectStyleSystemUltraThinMaterial : UIBlurEffectStyleSystemThinMaterial;
        UIVisualEffectView *fallback = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:material]];
        fallback.userInteractionEnabled = NO;
        fallback.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.fallbackView = fallback;
        [self insertSubview:fallback atIndex:0];
    }
    [self restyle];
    [self setNeedsLayout];
}

- (void)restyle {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    BOOL solid = self.backdropView == nil;
    CGFloat washAlpha, shine, rimAlpha;
    if (self.style == RHLiquidGlassStyleBar) {
        washAlpha = dark ? 0.06 : (solid ? 0.30 : 0.42);
        shine = dark ? 0.08 : 0.30;
        rimAlpha = dark ? 0.16 : 0.75;
    } else {
        washAlpha = dark ? 0.14 : 0.62;
        shine = dark ? 0.16 : 0.45;
        rimAlpha = dark ? 0.28 : 0.90;
    }
    self.fillLayer.backgroundColor = [UIColor colorWithWhite:1 alpha:washAlpha].CGColor;
    self.sheenLayer.colors = @[(id)[UIColor colorWithWhite:1 alpha:shine].CGColor,
                               (id)[UIColor colorWithWhite:1 alpha:0].CGColor];
    UIColor *rim = dark ? [UIColor colorWithWhite:1 alpha:rimAlpha] : [RHHexColor(0xD5DCF2) colorWithAlphaComponent:rimAlpha];
    self.rimLayer.borderColor = rim.CGColor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = CGRectGetHeight(self.bounds) / 2;
    self.layer.cornerRadius = radius;
    self.fillLayer.frame = self.bounds;
    self.sheenLayer.frame = self.bounds;
    self.rimLayer.frame = self.bounds;
    self.rimLayer.cornerRadius = radius;
    CGFloat scale = UIScreen.mainScreen.scale;
    self.rimLayer.borderWidth = (1.0 / scale) * (scale > 2 ? 2 : 1.5);
    self.fallbackView.layer.cornerRadius = radius;
    self.fallbackView.clipsToBounds = YES;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self restyle];
}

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
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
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

        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.iconView, self.titleLabel]];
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
    self.iconView.tintColor = on ? RHTheme.accentColor : RHTheme.secondaryTextColor;
    self.titleLabel.textColor = on ? RHTheme.textColor : RHTheme.secondaryTextColor;
    self.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
}

- (BOOL)accessibilityActivate {
    if (self.activate) self.activate();
    return YES;
}

@end

static const CGFloat RHLiquidDockHeight = 64;
static const CGFloat RHLiquidDockBottomGap = 6;
static const CGFloat RHLiquidDockInset = 4;
static const CGFloat RHLiquidDockOverlap = 8;

@interface RHLiquidDock : UIView
@property (nonatomic, copy) void (^onSelect)(NSUInteger index);
@property (nonatomic, readonly) NSUInteger selectedIndex;
- (instancetype)initWithTabBarItems:(NSArray<UITabBarItem *> *)tabBarItems selectedIndex:(NSUInteger)selectedIndex;
- (void)selectIndex:(NSUInteger)index animated:(BOOL)animated;
@end

@interface RHLiquidDock ()
@property (nonatomic) NSUInteger selectedIndex;
@property (nonatomic, strong) RHLiquidGlassView *glassView;
@property (nonatomic, strong) RHLiquidGlassView *lensView;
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
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.shadowColor = UIColor.blackColor.CGColor;
        self.layer.shadowRadius = 16;
        self.layer.shadowOffset = CGSizeMake(0, 6);
        self.items = [NSMutableArray array];
        self.selectionFeedback = [UISelectionFeedbackGenerator new];
        self.selectedIndex = selectedIndex;

        self.glassView = [[RHLiquidGlassView alloc] initWithStyle:RHLiquidGlassStyleBar];
        self.glassView.frame = self.bounds;
        self.glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:self.glassView];
        self.lensView = [[RHLiquidGlassView alloc] initWithStyle:RHLiquidGlassStyleLens];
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
    self.layer.cornerRadius = CGRectGetHeight(self.bounds) / 2;
    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:CGRectGetHeight(self.bounds) / 2].CGPath;
    self.layer.shadowOpacity = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.30 : 0.12;
    self.glassView.frame = self.bounds;

    CGSize size = self.lensSize;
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
    self.dockWidthConstraint = [self.liquidDock.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor constant:-48];
    self.dockPreferredWidthConstraint = [self.liquidDock.widthAnchor constraintEqualToAnchor:safe.widthAnchor constant:-48];
    self.dockPreferredWidthConstraint.priority = UILayoutPriorityDefaultHigh;
    self.dockBottomConstraint = [self.liquidDock.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-RHLiquidDockBottomGap];
    [NSLayoutConstraint activateConstraints:@[
        [self.liquidDock.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        self.dockWidthConstraint,
        [self.liquidDock.widthAnchor constraintLessThanOrEqualToConstant:420],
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
