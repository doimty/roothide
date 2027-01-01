// ref https://github.com/XsF1re/FlyJB-App

#import "BlacklistViewController.h"
#include "AppDelegate.h"
#import "AppInfo.h"
#import "UIComponent/RHTheme.h"

#include <math.h>
#include <sys/sysctl.h>

bool hasTrollstoreMarker(const char* path);
bool isRemovableBundlePath(const char* path);

@interface LSApplicationWorkspace : NSObject
+ (id)defaultWorkspace;
- (NSArray*)allApplications;
- (NSArray*)allInstalledApplications;
@end

@interface RHBlacklistSearchController : UISearchController
@end

@implementation RHBlacklistSearchController

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [RHTheme styleSearchBar:self.searchBar];
}

@end

@interface RHBlacklistCell : RHListCell
@property (nonatomic, strong) UISwitch *appSwitch;
@property (nonatomic, strong) UILongPressGestureRecognizer *longPressRecognizer;
@property (nonatomic) BOOL actionsConfigured;
@property (nonatomic, copy) NSString *representedBundleIdentifier;
@end

@implementation RHBlacklistCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier])) {
        [self setLeadingIconSize:40 leading:12 cornerRadius:10];
        self.secondaryLabel.numberOfLines = 1;
        self.secondaryLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        [self setMinimumContentHeight:60];
        _appSwitch = [UISwitch new];
        _appSwitch.onTintColor = RHTheme.accentColor;
        [self setTrailingAccessoryView:_appSwitch width:51];
        _longPressRecognizer = [UILongPressGestureRecognizer new];
        _longPressRecognizer.minimumPressDuration = 0.45;
        [self.contentView addGestureRecognizer:_longPressRecognizer];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.representedBundleIdentifier = nil;
    [self setMinimumContentHeight:60];
    [self setTrailingAccessoryView:self.appSwitch width:51];
}

@end

@interface BlacklistViewController () <UIGestureRecognizerDelegate> {
    UISearchController *searchController;
    NSArray *applications;
    NSArray *appsArray;
    
    NSMutableArray* filteredApps;
    BOOL isFiltered;
    
    BOOL blacklistDisabled;
    BOOL detectionExpanded;
    BOOL refreshingApplications;
    CGFloat lastLayoutWidth;
}
@property (nonatomic, copy) NSDictionary<NSString *, NSNumber *> *appConfiguration;
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *appIconCache;
@property (nonatomic, strong) NSOperationQueue *iconLoadQueue;
@property (nonatomic, strong) NSMutableSet<NSString *> *pendingIconLoads;
@property (nonatomic) NSUInteger iconCacheGeneration;
@property (nonatomic, strong) RHPageSubtitleView *pageSubtitle;
@property (nonatomic, strong) UIView *headerContainer;
@property (nonatomic, strong) RHCardView *detectionCard;
@property (nonatomic, strong) UIStackView *detectionContent;
@property (nonatomic, strong) NSLayoutConstraint *subtitleBottomConstraint;
@property (nonatomic, strong) NSLayoutConstraint *cardBottomConstraint;
@end

@implementation BlacklistViewController

- (BOOL)isIOS15Arm64e {
    static BOOL result = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion == 15) {
            cpu_subtype_t cpusubtype = 0;
            size_t len = sizeof(cpusubtype);
            sysctlbyname("hw.cpusubtype", &cpusubtype, &len, NULL, 0);
            result = (cpusubtype & ~CPU_SUBTYPE_MASK) == CPU_SUBTYPE_ARM64E;
        }
    });
    return result;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    for (UIView *view = touch.view; view && view != gestureRecognizer.view; view = view.superview) {
        if ([view isKindOfClass:UIControl.class]) return NO;
    }
    return YES;
}

- (void)detectionDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{ [self refreshDetectionHeader]; });
}

- (void)toggleDetectionCard {
    detectionExpanded = !detectionExpanded;
    [self refreshDetectionHeader];
}

- (void)dismissDetectionCard {
    RHDetectionCenter.shared.dismissedThisLaunch = YES;
    [self refreshDetectionHeader];
}

- (void)refreshDetectionHeader {
    RHDetectionCenter *center = RHDetectionCenter.shared;
    NSArray<NSDictionary<NSString *, NSString *> *> *items = center.items;
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    if (!self.headerContainer) {
        UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 1)];
        self.pageSubtitle = [[RHPageSubtitleView alloc] initWithSymbol:@"shield.lefthalf.filled"];
        self.pageSubtitle.translatesAutoresizingMaskIntoConstraints = NO;
        [container addSubview:self.pageSubtitle];
        RHCardView *card = [[RHCardView alloc] init];
        card.translatesAutoresizingMaskIntoConstraints = NO;
        [container addSubview:card];
        UIStackView *content = [[UIStackView alloc] init];
        content.axis = UILayoutConstraintAxisVertical;
        content.spacing = 12;
        content.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:content];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleDetectionCard)];
        tap.delegate = self;
        [card addGestureRecognizer:tap];
        self.subtitleBottomConstraint = [self.pageSubtitle.bottomAnchor constraintEqualToAnchor:container.bottomAnchor];
        self.cardBottomConstraint = [card.bottomAnchor constraintEqualToAnchor:container.bottomAnchor];
        [NSLayoutConstraint activateConstraints:@[
            [self.pageSubtitle.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
            [self.pageSubtitle.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
            [self.pageSubtitle.topAnchor constraintEqualToAnchor:container.topAnchor constant:6],
            [card.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
            [card.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
            [card.topAnchor constraintEqualToAnchor:self.pageSubtitle.bottomAnchor constant:12],
            [content.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
            [content.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
            [content.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
            [content.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16]
        ]];
        self.headerContainer = container;
        self.detectionCard = card;
        self.detectionContent = content;
    }
    UIView *container = self.headerContainer;
    RHCardView *card = self.detectionCard;
    UIStackView *content = self.detectionContent;
    for (UIView *view in content.arrangedSubviews) {
        [content removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    [self refreshAppSubtitle];
    if (![RHDetectionCenter cardEnabled] || center.dismissedThisLaunch || items.count == 0) {
        card.hidden = YES;
        self.cardBottomConstraint.active = NO;
        self.subtitleBottomConstraint.active = YES;
        [self sizeDetectionHeader:container width:width];
        return;
    }
    card.hidden = NO;
    self.subtitleBottomConstraint.active = NO;
    self.cardBottomConstraint.active = YES;

    UIStackView *summary = [[UIStackView alloc] init];
    summary.axis = UILayoutConstraintAxisHorizontal;
    summary.alignment = UIStackViewAlignmentCenter;
    summary.spacing = RHTheme.rowTextInset - 16 - 30;
    UIImageView *tile = [[UIImageView alloc] initWithImage:[RHTheme tileImageWithSymbol:@"exclamationmark" color:UIColor.systemOrangeColor size:30]];
    [tile.widthAnchor constraintEqualToConstant:30].active = YES;
    [tile.heightAnchor constraintEqualToConstant:30].active = YES;
    [summary addArrangedSubview:tile];

    UIStackView *labels = [[UIStackView alloc] init];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 3;
    UILabel *title = [[UILabel alloc] init];
    title.text = [NSString stringWithFormat:Localized(@"%lu jailbreak traces detected"), (unsigned long)items.count];
    title.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline];
    title.textColor = RHTheme.textColor;
    title.numberOfLines = 0;
    title.adjustsFontForContentSizeCategory = YES;
    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = detectionExpanded ? Localized(@"Some apps may detect the jailbreak") : Localized(@"Some apps may detect the jailbreak · Tap to view");
    subtitle.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    subtitle.textColor = RHTheme.secondaryTextColor;
    subtitle.numberOfLines = 0;
    subtitle.adjustsFontForContentSizeCategory = YES;
    [labels addArrangedSubview:title];
    [labels addArrangedSubview:subtitle];
    [summary addArrangedSubview:labels];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close.widthAnchor constraintEqualToConstant:44].active = YES;
    [close.heightAnchor constraintEqualToConstant:44].active = YES;
    [close setImage:[UIImage systemImageNamed:(detectionExpanded ? @"chevron.up" : @"xmark")] forState:UIControlStateNormal];
    close.tintColor = RHTheme.secondaryTextColor;
    if (!detectionExpanded) close.accessibilityLabel = Localized(@"Don't show again this launch");
    [close addTarget:self action:(detectionExpanded ? @selector(toggleDetectionCard) : @selector(dismissDetectionCard)) forControlEvents:UIControlEventTouchUpInside];
    [summary addArrangedSubview:close];
    [content addArrangedSubview:summary];

    if (detectionExpanded) {
        for (NSUInteger idx = 0; idx < items.count; idx++) {
            NSDictionary *item = items[idx];
            UIStackView *row = [[UIStackView alloc] init];
            row.axis = UILayoutConstraintAxisHorizontal;
            row.alignment = UIStackViewAlignmentTop;
            row.spacing = 10;
            UIView *dot = [[UIView alloc] init];
            dot.backgroundColor = RHTheme.warningColor;
            dot.layer.cornerRadius = 3.5;
            [dot.widthAnchor constraintEqualToConstant:7].active = YES;
            [dot.heightAnchor constraintEqualToConstant:7].active = YES;
            [row addArrangedSubview:dot];

            UIStackView *textStack = [[UIStackView alloc] init];
            textStack.axis = UILayoutConstraintAxisVertical;
            textStack.spacing = 3;
            UILabel *itemTitle = [[UILabel alloc] init];
            itemTitle.text = item[@"title"] ?: @"";
            itemTitle.font = [RHTheme fontOfSize:15 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
            itemTitle.textColor = RHTheme.textColor;
            itemTitle.numberOfLines = 0;
            itemTitle.adjustsFontForContentSizeCategory = YES;
            [textStack addArrangedSubview:itemTitle];
            NSString *detail = item[@"detail"] ?: @"";
            if (detail.length) {
                UILabel *itemDetail = [[UILabel alloc] init];
                itemDetail.text = detail;
                itemDetail.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
                itemDetail.textColor = RHTheme.secondaryTextColor;
                itemDetail.numberOfLines = 0;
                itemDetail.adjustsFontForContentSizeCategory = YES;
                [textStack addArrangedSubview:itemDetail];
            }
            [row addArrangedSubview:textStack];
            [content addArrangedSubview:row];
            if (idx + 1 < items.count) {
                UIView *separator = [[UIView alloc] init];
                separator.backgroundColor = RHTheme.separatorColor;
                [separator.heightAnchor constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale].active = YES;
                [content addArrangedSubview:separator];
            }
        }
        UIButton *dismiss = [UIButton buttonWithType:UIButtonTypeSystem];
        [dismiss setTitle:Localized(@"Don't show again this launch") forState:UIControlStateNormal];
        dismiss.titleLabel.font = [RHTheme fontOfSize:15 weight:UIFontWeightSemibold textStyle:UIFontTextStyleSubheadline];
        dismiss.titleLabel.adjustsFontForContentSizeCategory = YES;
        [dismiss setTitleColor:RHTheme.accentColor forState:UIControlStateNormal];
        [dismiss.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        dismiss.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [dismiss addTarget:self action:@selector(dismissDetectionCard) forControlEvents:UIControlEventTouchUpInside];
        [content addArrangedSubview:dismiss];
    }
    [self sizeDetectionHeader:container width:width];
}

- (void)refreshAppSubtitle {
    NSUInteger enabled = 0;
    for (RHMInstalledAppInfo *app in applications) {
        if (!blacklistDisabled && [self.appConfiguration[app.bundleIdentifier] boolValue]) enabled++;
    }
    self.pageSubtitle.textLabel.text = [NSString stringWithFormat:Localized(@"%lu apps · %lu added"), (unsigned long)applications.count, (unsigned long)enabled];
}

- (void)sizeDetectionHeader:(UIView *)container width:(CGFloat)width {
    CGFloat height = [container systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                           withHorizontalFittingPriority:UILayoutPriorityRequired
                                 verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
    container.frame = CGRectMake(0, 0, width, ceil(height));
    [container setNeedsLayout];
    [container layoutIfNeeded];
    self.tableView.tableHeaderView = container;
}

- (void)refreshSpinlockFooter {
    // Same condition as the old pop-up: iOS 15 arm64e with the spinlock fix applied.
    if (![self isIOS15Arm64e] || ![[AppDelegate getDefaultsForKey:@"spinlockFixApplied"] boolValue]) {
        self.tableView.tableFooterView = nil;
        return;
    }
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 1)];
    UIStackView *row = [[UIStackView alloc] init];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentTop;
    row.spacing = 8;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [footer addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.leadingAnchor constraintEqualToAnchor:footer.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset + 4],
        [row.trailingAnchor constraintEqualToAnchor:footer.trailingAnchor constant:-(RHTheme.insetGroupedHorizontalInset + 4)],
        [row.topAnchor constraintEqualToAnchor:footer.topAnchor constant:14],
        [row.bottomAnchor constraintEqualToAnchor:footer.bottomAnchor constant:-14]
    ]];
    UILabel *mark = [[UILabel alloc] init];
    mark.text = @"!";
    mark.textColor = RHTheme.warningColor;
    mark.font = [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleFootnote];
    mark.adjustsFontForContentSizeCategory = YES;
    [mark setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [mark setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [row addArrangedSubview:mark];
    UILabel *message = [[UILabel alloc] init];
    NSString *warning = Localized(@"\nFor iOS15 A12+ devices:\n\nthe blacklisted app will have its app extension disabled, and may cause a spinlock panic when the app is running in the foreground/background.\n\nYou can first try disabling tweak injection for this app in Choicy, and only blacklist the app if it doesn't work.");
    message.text = [warning stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    message.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleFootnote];
    message.textColor = RHTheme.secondaryTextColor;
    message.numberOfLines = 0;
    message.adjustsFontForContentSizeCategory = YES;
    [row addArrangedSubview:message];
    CGFloat height = [footer systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                        withHorizontalFittingPriority:UILayoutPriorityRequired
                              verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
    footer.frame = CGRectMake(0, 0, width, ceil(height));
    self.tableView.tableFooterView = footer;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [RHTheme styleSearchBar:searchController.searchBar];
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (fabs(width - lastLayoutWidth) > 0.5) {
        lastLayoutWidth = width;
        [self refreshDetectionHeader];
        [self refreshSpinlockFooter];
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (self.isViewLoaded && ![self.traitCollection.preferredContentSizeCategory isEqualToString:previousTraitCollection.preferredContentSizeCategory]) {
        [self refreshDetectionHeader];
        [self refreshSpinlockFooter];
    }
}

+ (instancetype)sharedInstance {
    static BlacklistViewController* sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

-(void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    if(isFiltered) {
        self->appsArray = [self sortAppList:YES];
    }
    isFiltered = false;
    [self.tableView reloadData];
}

-(void)reloadSearch {
    NSString* searchText = searchController.searchBar.text;
    if(searchText.length == 0) {
        isFiltered = false;
    } else {
        isFiltered = true;
        filteredApps = [[NSMutableArray alloc] init];
        searchText = searchText.lowercaseString;
        for (RHMInstalledAppInfo* app in appsArray) {
            NSRange nameRange = [app.name.lowercaseString rangeOfString:searchText options:NSCaseInsensitiveSearch];
            NSRange bundleIdRange = [app.bundleIdentifier.lowercaseString rangeOfString:searchText options:NSCaseInsensitiveSearch];
            if(nameRange.location != NSNotFound || bundleIdRange.location != NSNotFound) {
                [filteredApps addObject:app];
            }
        }
    }
}

-(void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self reloadSearch];
    [self.tableView reloadData];
}


- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.hidden = NO;
    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.backgroundView = [[RHBackdropView alloc] initWithFrame:self.tableView.bounds];
    self.tableView.backgroundColor = UIColor.clearColor;
    [RHTheme applyPageLayoutToTableView:self.tableView controller:self];
    [self.tableView registerClass:RHBlacklistCell.class forCellReuseIdentifier:@"Cell"];
    [self setContentScrollView:self.tableView forEdge:NSDirectionalRectEdgeTop];
    self.definesPresentationContext = YES;
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    
    [self setTitle:Localized(@"Blacklist")];
    
    [self refreshAppConfiguration];
    self.appIconCache = [NSCache new];
    self.appIconCache.countLimit = 512;
    self.appIconCache.totalCostLimit = 24 * 1024 * 1024;
    self.pendingIconLoads = [NSMutableSet new];
    self.iconLoadQueue = [NSOperationQueue new];
    self.iconLoadQueue.name = @"RootHide.BlacklistIcons";
    self.iconLoadQueue.maxConcurrentOperationCount = 2;
    self.iconLoadQueue.qualityOfService = NSQualityOfServiceUserInitiated;
    detectionExpanded = NO;
    
    isFiltered = false;
    
    searchController = [[RHBlacklistSearchController alloc] initWithSearchResultsController:nil];
    searchController.searchBar.delegate = self;
    searchController.searchBar.placeholder = Localized(@"name or identifier");
    [RHTheme styleSearchBar:searchController.searchBar];
    searchController.obscuresBackgroundDuringPresentation = NO;
    searchController.searchBar.tintColor = RHTheme.accentColor;
    searchController.searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleBottomMargin;
    self.navigationItem.searchController = searchController;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    
    UIRefreshControl *refreshControl = [[UIRefreshControl alloc] init];
    refreshControl.tintColor = RHTheme.secondaryTextColor;
    [refreshControl addTarget:self action:@selector(manualRefresh) forControlEvents:UIControlEventValueChanged];
    self.tableView.refreshControl = refreshControl;
    
    self->applications = @[];
    self->appsArray = @[];
    [self startRefresh:YES];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(autoRefresh)
                                          name:UIApplicationWillEnterForegroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(detectionDidChange:)
                                                  name:RHDetectionDidChangeNotification object:nil];
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (void)startRefresh:(BOOL)resort {
    if (refreshingApplications) return;
    refreshingApplications = YES;
    [self.tableView.refreshControl beginRefreshing];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSArray* newData = [self updateData];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshAppConfiguration];
            self.iconCacheGeneration++;
            [self.iconLoadQueue cancelAllOperations];
            [self.pendingIconLoads removeAllObjects];
            [self.appIconCache removeAllObjects];
            self->applications = newData;
            self->appsArray = [self sortAppList:resort];
            [self refreshAppSubtitle];
            [self reloadSearch];
            [self.tableView reloadData];
            [self.tableView.refreshControl endRefreshing];
            self->refreshingApplications = NO;
        });
    });
}

- (void)manualRefresh {
    [self startRefresh:YES];
}

- (void)autoRefresh {
    [self startRefresh:NO];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if ([self refreshAppConfiguration]) {
        self->appsArray = [self sortAppList:YES];
        [self reloadSearch];
        [self.tableView reloadData];
    }
    if (!refreshingApplications) {
        [self.tableView.refreshControl beginRefreshing];
        [self.tableView.refreshControl endRefreshing];
    }
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (BOOL)refreshAppConfiguration {
    NSDictionary *configuration = [AppDelegate getDefaultsForKey:@"appconfig"] ?: @{};
    BOOL disabled = [[AppDelegate getDefaultsForKey:@"blacklistDisabled"] boolValue];
    BOOL changed = ![self.appConfiguration isEqualToDictionary:configuration] || blacklistDisabled != disabled;
    self.appConfiguration = configuration;
    blacklistDisabled = disabled;
    return changed;
}

- (NSArray*)sortAppList:(BOOL)sortWithStatus {
    NSArray *result = nil;
    
    if(sortWithStatus)
    {
        NSDictionary *appconfig = self.appConfiguration;
        
        result = [applications sortedArrayUsingComparator:^NSComparisonResult(RHMInstalledAppInfo*app1, RHMInstalledAppInfo*app2) {

            BOOL enabled1 = [[appconfig objectForKey:app1.bundleIdentifier] boolValue];
            BOOL enabled2 = [[appconfig objectForKey:app2.bundleIdentifier] boolValue];
            
            if((enabled1&&!enabled2) || (!enabled1&&enabled2)) {
                return [@(enabled2) compare:@(enabled1)];
            }
            
            if(app1.isHiddenApp || app2.isHiddenApp) {
                return (enabled1&&enabled2) ? [@(app2.isHiddenApp) compare:@(app1.isHiddenApp)] : [@(app1.isHiddenApp) compare:@(app2.isHiddenApp)];
            }
            
            return [app1.name localizedStandardCompare:app2.name];
        }];
    }
    else
    {
        NSMutableArray *newapps = [NSMutableArray array];
        [applications enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*newobj, NSUInteger idx, BOOL * _Nonnull stop) {
            __block BOOL hasBeenContained = NO;
            [self->appsArray enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*obj, NSUInteger idx, BOOL * _Nonnull stop) {
                if ([obj.bundleIdentifier isEqualToString:newobj.bundleIdentifier]) {
                    hasBeenContained = YES;
                    *stop = YES;
                }
            }];
            if (!hasBeenContained) {
                [newapps addObject:newobj];
            }
        }];
        
        NSMutableArray *tmpArray = [NSMutableArray array];
        [self->appsArray enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*obj, NSUInteger idx, BOOL * _Nonnull stop) {
            [applications enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*newobj, NSUInteger idx, BOOL * _Nonnull stop) {
                if ([obj.bundleIdentifier isEqualToString:newobj.bundleIdentifier]) {
                    [tmpArray addObject:newobj];
                    *stop = YES;
                }
            }];
        }];

        [tmpArray addObjectsFromArray:newapps];
        result = tmpArray.copy;
    }
    
    return result;
}

- (NSArray*)updateData {
    NSMutableArray* applications = [NSMutableArray new];
    NSArray* allInstalledApplications = [LSApplicationWorkspace.defaultWorkspace allInstalledApplications];
    for(id proxy in allInstalledApplications)
    {
        RHMInstalledAppInfo* app = [RHMInstalledAppInfo appWithPrivateProxy:proxy];
        //if(!app.isHiddenApp && ([app.applicationType containsString:@"User"]))
        //some apps can be installed in trollstore but detect jailbreak
        if(!app.isHiddenApp
           && ![app.bundleIdentifier hasPrefix:@"com.apple."]
           && isRemovableBundlePath(app.bundleURL.path.fileSystemRepresentation))
        {
            [applications addObject:app];
        }
    }
    
    return applications;
}

#pragma mark - Table view data source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return isFiltered? filteredApps.count : appsArray.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"Applist";
}

- (nullable UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    return [[UIView alloc] init];
}
- (nullable UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    return [[UIView alloc] init];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];//
}

- (void)loadIconForApp:(RHMInstalledAppInfo *)app {
    NSString *identifier = app.bundleIdentifier;
    if (!identifier.length || [self.pendingIconLoads containsObject:identifier]) return;
    [self.pendingIconLoads addObject:identifier];
    NSUInteger generation = self.iconCacheGeneration;
    CGFloat scale = self.tableView.traitCollection.displayScale ?: UIScreen.mainScreen.scale;
    [self.iconLoadQueue addOperationWithBlock:^{
        @autoreleasepool {
            UIImage *image = app.icon;
            UIImage *icon = nil;
            if (image) {
                UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
                format.scale = scale;
                format.opaque = NO;
                UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(38, 38) format:format];
                icon = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
                    [image drawInRect:CGRectMake(0, 0, 38, 38)];
                }];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                // Discard work belonging to a previous app-list refresh.
                if (generation != self.iconCacheGeneration) return;
                [self.pendingIconLoads removeObject:identifier];
                if (!icon) return;
                CGImageRef cgImage = icon.CGImage;
                NSUInteger cost = cgImage ? CGImageGetBytesPerRow(cgImage) * CGImageGetHeight(cgImage) : 38 * 38 * 4;
                [self.appIconCache setObject:icon forKey:identifier cost:cost];
                for (RHBlacklistCell *cell in self.tableView.visibleCells) {
                    if ([cell.representedBundleIdentifier isEqualToString:identifier]) {
                        cell.leadingIconView.image = icon;
                    }
                }
            });
        }
    }];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RHBlacklistCell *cell = (RHBlacklistCell *)[tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
    
    cell.representedBundleIdentifier = app.bundleIdentifier;
    UIImage *icon = [self.appIconCache objectForKey:app.bundleIdentifier];
    cell.leadingIconView.image = icon ?: [RHTheme tileImageWithSymbol:@"square.grid.2x2.fill" color:RHTheme.secondaryTextColor size:40];
    if (!icon) [self loadIconForApp:app];
    
    cell.primaryLabel.text = app.name;
    cell.secondaryLabel.text = app.bundleIdentifier;
    [cell.appSwitch setOn:!blacklistDisabled && [self.appConfiguration[app.bundleIdentifier] boolValue] animated:NO];
    if (!cell.actionsConfigured) {
        [cell.appSwitch addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.longPressRecognizer.delegate = self;
        [cell.longPressRecognizer addTarget:self action:@selector(cellLongPress:)];
        cell.actionsConfigured = YES;
    }
    
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([cell isKindOfClass:RHGroupedCell.class]) [(RHGroupedCell *)cell rh_applyPositionInTableView:tableView indexPath:indexPath];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 60; }
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section { return 16; }

- (NSIndexPath *)indexPathForView:(UIView *)view {
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    return view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
}

- (void)cellLongPress:(UIGestureRecognizer *)recognizer
{
    if (recognizer.state == UIGestureRecognizerStateBegan)
    {
        NSIndexPath *indexPath = [self indexPathForView:recognizer.view];
        if (!indexPath) return;
        
        RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
        
        if(hasTrollstoreMarker(app.bundleURL.path.fileSystemRepresentation)) return;
        
        RHGlassAction* cleanAction = [RHGlassAction actionWithTitle:Localized(@"Clear App Data") style:RHGlassActionStyleDestructive handler:^
        {
            void killAllForBundle(const char* bundlePath);
            killAllForBundle(app.bundleURL.path.UTF8String);
            
            NSString* error = nil;
            if(geteuid()==0 && getegid()==0) {
                NSString* clearAppData(RHMInstalledAppInfo* app);
                error = clearAppData(app);
            } else {
                NSString* RootUserClearAppData(RHMInstalledAppInfo* app);
                error = RootUserClearAppData(app);
            }
            if(error) {
                [AppDelegate showMessage:error title:Localized(@"Error")];
            } else {
                [RHGlassToast show:Localized(@"Cleaned up")];
            }
        }];
        RHGlassAction* cancelAction = [RHGlassAction actionWithTitle:Localized(@"Cancel") style:RHGlassActionStyleCancel handler:nil];
        NSString* appName = app.name ?: @"";
        NSString* bundleIdentifier = app.bundleIdentifier ?: @"";
        NSArray<RHGlassAction*>* menuActions = @[
            [RHGlassAction actionWithTitle:Localized(@"Copy Bundle ID") symbol:@"doc.on.doc" style:RHGlassActionStyleDefault handler:^{
                UIPasteboard.generalPasteboard.string = bundleIdentifier;
                [RHGlassToast show:Localized(@"Copied")];
            }],
            [RHGlassAction actionWithTitle:Localized(@"Clear App Data") symbol:@"trash" style:RHGlassActionStyleDestructive handler:^{
                [RHGlassDialog showConfirmWithTitle:[NSString stringWithFormat:Localized(@"Clear data of %@?"), appName]
                                            message:Localized(@"The app's documents, caches and settings will be deleted. This cannot be undone.")
                                            actions:@[cleanAction, cancelAction]];
            }]
        ];
        [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
        UIView* sourceView = recognizer.view;
        CGPoint touch = [recognizer locationInView:sourceView];
        [RHGlassMenu showActions:menuActions title:appName subtitle:bundleIdentifier fromView:sourceView sourceRect:CGRectMake(touch.x, 0, 1, CGRectGetHeight(sourceView.bounds))];
    }
}

- (void)switchChanged:(id)sender {
    UISwitch *switchInCell = (UISwitch *)sender;
    NSIndexPath *indexPath = [self indexPathForView:switchInCell];
    if (!indexPath) return;
    
    RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
    
    if(blacklistDisabled)
    {
        [switchInCell setOn:NO];
        
        NSString* msg = Localized(@"Blacklist is not supported in current environment.");
        if([NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.bootstrapped")]
           || [NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.thebootstrapped")])
        {
            msg = Localized(@"Apps are blacklisted by default in current environment, just disable tweaks for this app in the AppList of Bootstrap.");
        }
        
        [AppDelegate showMessage:msg title:@""];
        
        return;
    }
    
    
    if([NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.thebootstrapped")])
    {
        if([NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingString:@"/../.appbackup"]]
           || [NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingPathExtension:@"appbackup"]]
           || [NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingPathComponent:@".jbroot"]])
        {
            [AppDelegate showMessage:Localized(@"This app is tweaked by Bootstrap, please disable tweak for it in the AppList of Bootstrap first.") title:@""];
            [switchInCell setOn:NO];
            return;
        }
    }
    
    // The iOS 15 A12+ spinlock warning is no longer a pop-up: it is the list footer (refreshSpinlockFooter).
    
    NSMutableDictionary* appconfig = [[AppDelegate getDefaultsForKey:@"appconfig"] mutableCopy];
    if(!appconfig) appconfig = [[NSMutableDictionary alloc] init];
    [appconfig setObject:@(switchInCell.on) forKey:app.bundleIdentifier];
    [AppDelegate setDefaults:appconfig forKey:@"appconfig"];
    self.appConfiguration = appconfig;
    [self refreshAppSubtitle];
    
    void killAllForBundle(const char* bundlePath);
    killAllForBundle(app.bundleURL.path.UTF8String);
    
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView == self.tableView) [RHTheme updateNavigationBarOfController:self scrollView:scrollView];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [RHTheme updateNavigationBarOfController:self scrollView:self.tableView];
}

@end
