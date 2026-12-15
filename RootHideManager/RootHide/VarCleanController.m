#import "varCleanController.h"
#include "AppDelegate.h"
#import "ZFCheckbox.h"
#import "UIComponent/RHTheme.h"

// Read and written only on the main thread, by both refresh and clean.
static BOOL tableDataBusy = NO;
static const CGFloat RHVarCleanActionBarHeight = 50.0;
static const CGFloat RHVarCleanActionBarGap = 8.0;

static NSString *RHVarCleanSymbol(NSString *name, BOOL isFolder) {
    if (isFolder) return @"folder.fill";
    static NSDictionary<NSString *, NSString *> *symbols;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        symbols = @{@"plist": @"doc.text.fill", @"json": @"doc.text.fill",
                    @"db": @"cylinder.split.1x2.fill", @"sqlite": @"cylinder.split.1x2.fill",
                    @"log": @"doc.plaintext.fill", @"txt": @"doc.plaintext.fill"};
    });
    return symbols[name.pathExtension.lowercaseString] ?: @"doc.fill";
}

@interface RHVarCleanCell : RHListCell
@property (nonatomic, strong) ZFCheckbox *checkbox;
@end

@implementation RHVarCleanCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
        self.primaryLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
        self.secondaryLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
        self.secondaryLabel.textColor = RHTheme.secondaryTextColor;
        _checkbox = [[ZFCheckbox alloc] initWithFrame:CGRectMake(0, 0, 24, 24)];
        _checkbox.userInteractionEnabled = NO; // Passthrough to didSelectRowAtIndexPath.
        _checkbox.backgroundColor = UIColor.clearColor;
        [self setTrailingAccessoryView:_checkbox width:24];
        [NSLayoutConstraint activateConstraints:@[
            [_checkbox.widthAnchor constraintEqualToConstant:24],
            [_checkbox.heightAnchor constraintEqualToConstant:24]
        ]];
    }
    return self;
}

@end

@interface varCleanController ()
@property (nonatomic, retain) NSMutableArray* tableData;
@property (nonatomic, strong) RHCardView *heroCard;
@property (nonatomic, strong) RHRingView *heroRing;
@property (nonatomic, strong) UILabel *heroTitleLabel;
@property (nonatomic, strong) UILabel *heroSelectedLabel;
@property (nonatomic, strong) UIButton *cleanActionButton;
@property (nonatomic, strong) UISelectionFeedbackGenerator *selectionFeedbackGenerator;
@property (nonatomic) UIEdgeInsets baseTableContentInset;
@property (nonatomic) UIEdgeInsets baseScrollIndicatorInsets;
@property (nonatomic) BOOL cleanActionVisible;
@property (nonatomic) CGFloat heroLayoutWidth;
@property (nonatomic) BOOL heroHeaderNeedsLayout;
@end

@implementation varCleanController

- (instancetype)init {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    return self;
}

+ (instancetype)sharedInstance {
    static varCleanController* sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}


- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.hidden = NO;

    [self setContentScrollView:self.tableView forEdge:NSDirectionalRectEdgeTop];

    self.tableView.tableFooterView = [[UIView alloc] init];
    self.clearsSelectionOnViewWillAppear = NO;
    self.tableView.backgroundView = [[RHBackdropView alloc] initWithFrame:self.tableView.bounds];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.sectionHeaderTopPadding = 16;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 64;
    [self.tableView registerClass:RHVarCleanCell.class forCellReuseIdentifier:@"Cell"];
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 62, 0, 16);
    self.tableView.cellLayoutMarginsFollowReadableWidth = NO;
    
    [RHTheme applyInlineTitle:Localized(@"varClean") toViewController:self];
    
    UIBarButtonItem *button = [[UIBarButtonItem alloc] initWithTitle:Localized(@"Select All") style:UIBarButtonItemStylePlain target:self action:@selector(batchSelect)];
    self.navigationItem.rightBarButtonItem = button;
    
    self.tableData = [[NSMutableArray alloc] init];
    [self buildHeroHeader];
    [self buildCleanActionButton];
    self.selectionFeedbackGenerator = [UISelectionFeedbackGenerator new];
    self.baseTableContentInset = self.tableView.contentInset;
    self.baseScrollIndicatorInsets = self.tableView.scrollIndicatorInsets;
    [self updateSelectionControlsAnimated:NO];
    
    UIRefreshControl *refreshControl = [[UIRefreshControl alloc] init];
    refreshControl.tintColor = [UIColor grayColor];
    [refreshControl addTarget:self action:@selector(manualRefresh) forControlEvents:UIControlEventValueChanged];
    self.tableView.refreshControl = refreshControl;
    
    UIAlertController* alert = [UIAlertController alertControllerWithTitle:Localized(@"Scanning...") message:@"" preferredStyle:UIAlertControllerStyleAlert];

    alert.modalInPresentation = YES;
    
    [self presentViewController:alert animated:YES completion:^{
        if(tableDataBusy) {
            [alert dismissViewControllerAnimated:YES completion:nil];
            return;
        }
        tableDataBusy = YES;
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            NSMutableArray* newData = [self updateData:NO];
            dispatch_async(dispatch_get_main_queue(), ^{
                self.tableData = newData;
                [self refreshHero];
                [self.tableView reloadData];
                [alert dismissViewControllerAnimated:YES completion:nil];
                tableDataBusy = NO;
            });
        });
    }];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(autoRefresh)
                                          name:UIApplicationWillEnterForegroundNotification object:nil];
}

- (void)buildHeroHeader {
    CGFloat contentInset = RHTheme.cardContentInset;
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    self.heroCard = [[RHCardView alloc] initWithFrame:CGRectZero];
    self.heroCard.cornerRadius = RHTheme.cardCornerRadius;
    self.heroRing = [[RHRingView alloc] initWithFrame:CGRectZero];
    self.heroTitleLabel = [UILabel new];
    self.heroTitleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline];
    self.heroTitleLabel.textColor = RHTheme.textColor;
    self.heroTitleLabel.numberOfLines = 0;
    self.heroTitleLabel.adjustsFontForContentSizeCategory = YES;
    self.heroSelectedLabel = [UILabel new];
    self.heroSelectedLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    self.heroSelectedLabel.textColor = RHTheme.secondaryTextColor;
    self.heroSelectedLabel.adjustsFontForContentSizeCategory = YES;
    UIStackView *heroTextStack = [[UIStackView alloc] initWithArrangedSubviews:@[self.heroTitleLabel, self.heroSelectedLabel]];
    heroTextStack.translatesAutoresizingMaskIntoConstraints = NO;
    heroTextStack.axis = UILayoutConstraintAxisVertical;
    heroTextStack.alignment = UIStackViewAlignmentLeading;
    heroTextStack.spacing = 4;
    self.heroRing.translatesAutoresizingMaskIntoConstraints = NO;
    self.heroCard.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.heroCard];
    [self.heroCard addSubview:self.heroRing];
    [self.heroCard addSubview:heroTextStack];
    [NSLayoutConstraint activateConstraints:@[
        [self.heroCard.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [self.heroCard.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-8],
        [self.heroRing.topAnchor constraintEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [self.heroRing.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:contentInset],
        [self.heroRing.widthAnchor constraintEqualToConstant:64],
        [self.heroRing.heightAnchor constraintEqualToConstant:64],
        [self.heroRing.bottomAnchor constraintEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset],
        [heroTextStack.leadingAnchor constraintEqualToAnchor:self.heroRing.trailingAnchor constant:14],
        [heroTextStack.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-contentInset],
        [heroTextStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [heroTextStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset],
        [heroTextStack.centerYAnchor constraintEqualToAnchor:self.heroRing.centerYAnchor]
    ]];
    self.tableView.tableHeaderView = container;
    [self refreshHero];
}

- (void)buildCleanActionButton {
    self.cleanActionButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.cleanActionButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.cleanActionButton.backgroundColor = RHTheme.accentFillColor;
    self.cleanActionButton.tintColor = UIColor.whiteColor;
    self.cleanActionButton.layer.cornerRadius = RHVarCleanActionBarHeight / 2.0;
    self.cleanActionButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.cleanActionButton.layer.shadowColor = UIColor.blackColor.CGColor;
    self.cleanActionButton.layer.shadowOpacity = 0.18;
    self.cleanActionButton.layer.shadowRadius = 12.0;
    self.cleanActionButton.layer.shadowOffset = CGSizeMake(0, 4);
    self.cleanActionButton.titleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline];
    self.cleanActionButton.titleLabel.adjustsFontForContentSizeCategory = YES;
    [self.cleanActionButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [self.cleanActionButton addTarget:self action:@selector(varClean) forControlEvents:UIControlEventTouchUpInside];
    self.cleanActionButton.alpha = 0.0;
    self.cleanActionButton.hidden = YES;
    UIView *overlayHost = self.navigationController ? self.navigationController.view : self.view;
    [overlayHost addSubview:self.cleanActionButton];
    UILayoutGuide *safeArea = overlayHost.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.cleanActionButton.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:10],
        [self.cleanActionButton.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-10],
        [self.cleanActionButton.bottomAnchor constraintEqualToAnchor:safeArea.bottomAnchor constant:-RHVarCleanActionBarGap],
        [self.cleanActionButton.heightAnchor constraintEqualToConstant:RHVarCleanActionBarHeight]
    ]];
}

- (NSUInteger)cleanableItemCount {
    NSUInteger count = 0;
    for (NSDictionary *group in self.tableData) {
        for (NSDictionary *item in group[@"items"]) {
            if (![item[@"ignored"] boolValue]) count++;
        }
    }
    return count;
}

- (NSUInteger)selectedItemCount {
    NSUInteger count = 0;
    for (NSDictionary *group in self.tableData) {
        for (NSDictionary *item in group[@"items"]) {
            if ([item[@"checked"] boolValue]) count++;
        }
    }
    return count;
}

- (BOOL)allCleanableItemsSelected {
    BOOL hasCleanableItems = NO;
    for (NSDictionary *group in self.tableData) {
        for (NSDictionary *item in group[@"items"]) {
            if ([item[@"ignored"] boolValue]) continue;
            hasCleanableItems = YES;
            if (![item[@"checked"] boolValue]) return NO;
        }
    }
    return hasCleanableItems;
}

- (BOOL)groupAtIndexHasAllItemsSelected:(NSInteger)section {
    if (section < 0 || section >= (NSInteger)self.tableData.count) return NO;
    NSArray *items = self.tableData[section][@"items"];
    BOOL hasCleanableItems = NO;
    for (NSDictionary *item in items) {
        if ([item[@"ignored"] boolValue]) continue;
        hasCleanableItems = YES;
        if (![item[@"checked"] boolValue]) return NO;
    }
    return hasCleanableItems;
}

- (void)refreshHero {
    if (!self.heroRing) return;
    NSUInteger cleanable = [self cleanableItemCount];
    NSUInteger selected = [self selectedItemCount];
    self.heroRing.valueLabel.text = [NSString stringWithFormat:@"%lu", (unsigned long)cleanable];
    self.heroRing.unitLabel.text = Localized(@"items");
    self.heroTitleLabel.text = [NSString stringWithFormat:Localized(@"%lu items cleanable"), (unsigned long)cleanable];
    self.heroSelectedLabel.text = [NSString stringWithFormat:Localized(@"%lu selected"), (unsigned long)selected];
    [self updateSelectionControlsAnimated:YES];
    self.heroHeaderNeedsLayout = YES;
    [self.view setNeedsLayout];
}

- (void)updateSelectionControlsAnimated:(BOOL)animated {
    NSUInteger selected = [self selectedItemCount];
    self.navigationItem.rightBarButtonItem.title = Localized([self allCleanableItemsSelected] ? @"Deselect All" : @"Select All");
    if (!self.cleanActionButton) return;

    NSString *title = [NSString stringWithFormat:Localized(@"Clean Selected (%lu)"), (unsigned long)selected];
    [self.cleanActionButton setTitle:title forState:UIControlStateNormal];
    BOOL shouldShow = selected > 0;
    if (shouldShow == self.cleanActionVisible) return;

    self.cleanActionVisible = shouldShow;
    UIEdgeInsets contentInsets = self.baseTableContentInset;
    UIEdgeInsets indicatorInsets = self.baseScrollIndicatorInsets;
    CGFloat actionInset = RHVarCleanActionBarHeight + RHVarCleanActionBarGap;
    contentInsets.bottom += shouldShow ? actionInset : 0.0;
    indicatorInsets.bottom += shouldShow ? actionInset : 0.0;
    void (^updateInsets)(void) = ^{
        self.tableView.contentInset = contentInsets;
        self.tableView.scrollIndicatorInsets = indicatorInsets;
    };

    if (shouldShow) {
        self.cleanActionButton.hidden = NO;
        self.cleanActionButton.userInteractionEnabled = YES;
        self.cleanActionButton.transform = CGAffineTransformMakeTranslation(0, 14);
        self.cleanActionButton.alpha = 0.0;
        if (animated) {
            [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
                updateInsets();
                self.cleanActionButton.alpha = 1.0;
                self.cleanActionButton.transform = CGAffineTransformIdentity;
            } completion:nil];
        } else {
            updateInsets();
            self.cleanActionButton.alpha = 1.0;
            self.cleanActionButton.transform = CGAffineTransformIdentity;
        }
    } else {
        self.cleanActionButton.userInteractionEnabled = NO;
        if (animated) {
            [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
                updateInsets();
                self.cleanActionButton.alpha = 0.0;
                self.cleanActionButton.transform = CGAffineTransformMakeTranslation(0, 14);
            } completion:^(BOOL finished) {
                if (!self.cleanActionVisible) self.cleanActionButton.hidden = YES;
            }];
        } else {
            updateInsets();
            self.cleanActionButton.alpha = 0.0;
            self.cleanActionButton.transform = CGAffineTransformMakeTranslation(0, 14);
            self.cleanActionButton.hidden = YES;
        }
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.cleanActionButton.superview) [self.cleanActionButton.superview bringSubviewToFront:self.cleanActionButton];
    UIView *header = self.tableView.tableHeaderView;
    if (!header) return;
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    if (!self.heroHeaderNeedsLayout && fabs(width - self.heroLayoutWidth) <= 0.5) return;
    self.heroHeaderNeedsLayout = NO;
    self.heroLayoutWidth = width;
    header.frame = CGRectMake(0, 0, width, header.frame.size.height);
    CGSize fitting = [header systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                         withHorizontalFittingPriority:UILayoutPriorityRequired
                               verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    if (fabs(header.frame.size.height - fitting.height) > 0.5) {
        header.frame = CGRectMake(0, 0, width, fitting.height);
        self.tableView.tableHeaderView = header;
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (![self.traitCollection.preferredContentSizeCategory isEqualToString:previousTraitCollection.preferredContentSizeCategory]) {
        self.heroHeaderNeedsLayout = YES;
        if (self.isViewLoaded) [self.view setNeedsLayout];
    }
}

- (void)batchSelect {
    if (tableDataBusy) return;
    BOOL deselect = [self allCleanableItemsSelected];
    for (NSDictionary *group in self.tableData) {
        for (NSMutableDictionary *item in group[@"items"]) {
            if ([item[@"ignored"] boolValue]) continue;
            item[@"checked"] = @(!deselect);
        }
    }
    [self.tableView reloadData];
    [self refreshHero];
}

- (void)groupSelectButtonTapped:(UIButton *)sender {
    if (tableDataBusy) return;
    NSInteger section = sender.tag;
    if (section < 0 || section >= (NSInteger)self.tableData.count) return;

    NSMutableArray *items = self.tableData[section][@"items"];
    BOOL deselect = [self groupAtIndexHasAllItemsSelected:section];
    for (NSMutableDictionary *item in items) {
        if ([item[@"ignored"] boolValue]) continue;
        item[@"checked"] = @(!deselect);
    }
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:section] withRowAnimation:UITableViewRowAnimationNone];
    [self refreshHero];
}

- (void)startRefresh:(BOOL)keepState {
    if(tableDataBusy) return;
    tableDataBusy = YES;
    [self.tableView.refreshControl beginRefreshing];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSMutableArray* newData = [self updateData:keepState];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.tableData = newData;
            [self refreshHero];
            [self.tableView reloadData];
            [self.tableView.refreshControl endRefreshing];
            tableDataBusy = NO;
        });
    });
}

- (void)manualRefresh {
    [self startRefresh:NO];
}

- (void)autoRefresh {
    [self startRefresh:YES];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    self.cleanActionButton.hidden = YES;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.cleanActionButton.hidden = !self.cleanActionVisible;
    if(tableDataBusy) return;
    [self.tableView.refreshControl beginRefreshing];
    [self.tableView.refreshControl endRefreshing];
}

NSArray* GetDirectoryContents(NSString* path)
{
    NSError* error=nil;
    NSArray* contents = [NSFileManager.defaultManager contentsOfDirectoryAtPath:path error:&error];
    if(!contents) {
        NSLog(@"contentsOfDirectoryAtPath: %@ : %@", path, error);
        return nil;
    }
    
    NSMutableArray* result = [NSMutableArray new];
    for(NSString* item in contents) {
        NSString* fullPath = [path stringByAppendingPathComponent:item];

        BOOL isDirectory = NO;
        BOOL exists = [NSFileManager.defaultManager fileExistsAtPath:fullPath isDirectory:&isDirectory];
        [result addObject:@{@"name":item, @"isDirectory":@(exists && isDirectory)}];
    }
    return result;
}

- (BOOL)validateRules:(NSDictionary*)rules
{
    if(![rules isKindOfClass:NSDictionary.class])
        return NO;

    for (NSString* path in rules)
    {
        if(![path isKindOfClass:NSString.class])
            return NO;

        NSDictionary* rule = rules[path];
        if(![rule isKindOfClass:NSDictionary.class])
            return NO;

        NSString* defaultMode = rule[@"default"];
        if(defaultMode && ![@[@"whitelist", @"blacklist"] containsObject:defaultMode])
            return NO;

        for (NSString* key in @[@"whitelist", @"blacklist"])
        {
            NSArray* list = rule[key];
            if(!list) continue;

            if(![list isKindOfClass:NSArray.class])
                return NO;

            for (id item in list)
            {
                if([item isKindOfClass:NSString.class])
                    continue;
                    
                if(![item isKindOfClass:NSDictionary.class])
                    return NO;

                NSString* name = item[@"name"];
                NSString* match = item[@"match"];

                if(![name isKindOfClass:NSString.class] || ![match isKindOfClass:NSString.class])
                    return NO;

                if([match isEqualToString:@"include"])
                    continue;

                if(![match isEqualToString:@"regexp"])
                    return NO;

                if(![NSRegularExpression regularExpressionWithPattern:name options:0 error:nil])
                    return NO;
            }
        }
    }
    return YES;
}

- (void)updateForRules:(NSDictionary*)rules customed:(NSMutableDictionary*)customedRules newData:(NSMutableArray*)newData keepState:(BOOL)keepState
{
    for (NSString* path in rules)
    {
        NSMutableArray *folders = [[NSMutableArray alloc] init];
        NSMutableArray *files = [[NSMutableArray alloc] init];
        
        NSDictionary* ruleItem = [rules objectForKey:path];
        
        NSFileManager *fileManager = [NSFileManager defaultManager];
        
        NSError* error=nil;
        NSArray* contents = GetDirectoryContents(path);
        if(!contents && [fileManager fileExistsAtPath:path])
        {
            if(geteuid()!=0 || getegid()!=0)
            {
                NSLog(@"try RootUserGetDirectoryContents: %@", path);
                NSString* cacheFile = jbroot(@"/tmp/.dircontentscache");
                BOOL RootUserGetDirectoryContents(NSString*, NSString*);
                BOOL ret = RootUserGetDirectoryContents(path, cacheFile);
                if(ret) {
                    contents = [NSArray arrayWithContentsOfFile:cacheFile];
                    [fileManager removeItemAtPath:cacheFile error:nil];
                }
            }
        }
        
        NSArray *whiteList = ruleItem[@"whitelist"];
        NSArray *blackList = ruleItem[@"blacklist"];
        
        NSDictionary* customedRuleItem = customedRules[path];
        NSArray* customedWhiteList = customedRuleItem[@"whitelist"];
        NSArray* customedBlackList = customedRuleItem[@"blacklist"];
        [customedRules removeObjectForKey:path];
        
        NSMutableDictionary *tableGroup = @{
            @"group": path,
            @"items": @[]
        }.mutableCopy;
        
        for (NSDictionary* item in contents) {
            
            NSString* file = item[@"name"];
            
            BOOL checked = NO;
            BOOL ignored = NO;
            
            // blacklist priority
            if([self checkFileInList:file List:blackList])
            {
                if([self checkFileInList:file List:customedWhiteList]) {
                    ignored = YES;
                    checked = NO;
                } else {
                    checked = YES;
                }
            }
            else if([self checkFileInList:file List:customedBlackList])
            {
                checked = YES;
            }
            else if([self checkFileInList:file List:whiteList])
            {
                continue;
            }
            else if([ruleItem[@"default"] isEqualToString:@"blacklist"])
            {
                if([self checkFileInList:file List:customedWhiteList] || [customedRuleItem[@"default"] isEqualToString:@"whitelist"]) {
                    ignored = YES;
                    checked = NO;
                }
                else {
                    checked = YES;
                }
            }
            else if([ruleItem[@"default"] isEqualToString:@"whitelist"])
            {
                if([customedRuleItem[@"default"] isEqualToString:@"blacklist"]) {
                    checked = YES;
                } else {
                    continue;
                }
            }
            else
            {
                if([self checkFileInList:file List:customedWhiteList] || [customedRuleItem[@"default"] isEqualToString:@"whitelist"]) {
                    ignored = YES;
                    checked = NO;
                }
                else if([customedRuleItem[@"default"] isEqualToString:@"blacklist"]) {
                    checked = YES;
                }
                else {
                    checked = NO;
                }
            }
            
            if(keepState)
            {
                for(NSDictionary* group in self.tableData)
                {
                    if([group[@"group"] isEqualToString:path])
                    {
                        for(NSDictionary* item in group[@"items"])
                        {
                            if([item[@"name"] isEqualToString:file])
                            {
                                if(!ignored) {
                                    checked = [item[@"checked"] boolValue];
                                }
                                break;
                            }
                        }
                        break;
                    }
                }
            }
            
            NSString *fullPath = [path stringByAppendingPathComponent:file];
            
            BOOL isFolder = [item[@"isDirectory"] boolValue];
            
            NSMutableDictionary *tableItem = @{
                @"name": file,
                @"path": fullPath,
                @"isFolder": @(isFolder),
                @"symbol": RHVarCleanSymbol(file, isFolder),
                @"checked": @(checked),
                @"ignored": @(ignored),
            }.mutableCopy;
            
            if(isFolder) {
                [folders addObject:tableItem];
            } else {
                [files addObject:tableItem];
            }
        }
        
        NSSortDescriptor *sortDescriptor = [NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)];
        NSArray *sortedFolders = [folders sortedArrayUsingDescriptors:@[sortDescriptor]];
        NSArray *sortedFiles = [files sortedArrayUsingDescriptors:@[sortDescriptor]];
        
        tableGroup[@"error"] = @(!contents && [fileManager fileExistsAtPath:path]);
        tableGroup[@"items"] = [[sortedFolders arrayByAddingObjectsFromArray:sortedFiles] mutableCopy];
        [newData addObject:tableGroup];
    }
}

- (NSMutableArray*)updateData:(BOOL)keepState
{
    NSLog(@"updateData...");
    NSMutableArray* newData = [[NSMutableArray alloc] init];
    
    NSString *rulesFilePath = jbroot(@"/var/mobile/Library/RootHide/varCleanRules.plist");
    NSDictionary *rules = [NSDictionary dictionaryWithContentsOfFile:rulesFilePath];
    
    NSString *customedRulesFilePath = jbroot(@"/var/mobile/Library/RootHide/varCleanRules-custom.plist");
    NSMutableDictionary *customedRules = [NSMutableDictionary dictionaryWithContentsOfFile:customedRulesFilePath];

    if(![self validateRules:customedRules]) customedRules = nil;
    
    [self updateForRules:rules customed:customedRules newData:newData keepState:keepState];
    //continue processing the remaining paths that are not in the built-in list
    [self updateForRules:customedRules customed:nil newData:newData keepState:keepState];

    NSComparator sorter = ^NSComparisonResult(NSDictionary* a, NSDictionary* b)
    {
        if([a[@"items"] count]!=0 && [b[@"items"] count]==0) return NSOrderedAscending;
        if([a[@"items"] count]==0 && [b[@"items"] count]!=0) return NSOrderedDescending;
        
        return [a[@"group"] compare:b[@"group"]];
    };
    [newData sortUsingComparator:sorter];
    
    return newData;
}

- (BOOL)checkFileInList:(NSString *)fileName List:(NSArray*)list
{
    for (NSObject* item in list) {
        if([item isKindOfClass:NSString.class]) {
            if ([fileName isEqualToString:(NSString*)item]) {
                return YES;
            }
        } else if([item isKindOfClass:NSDictionary.class]) {
            NSDictionary* condition = (NSDictionary*)item;
            NSString *name = condition[@"name"];
            NSString *match = condition[@"match"];
            
            if ([match isEqualToString:@"include"]) {
                if ([fileName rangeOfString:name].location != NSNotFound) {
                    return YES;
                }
            } else if ([match isEqualToString:@"regexp"]) {
                NSRegularExpression *regex = [[NSRegularExpression alloc] initWithPattern:name options:0 error:nil];
                NSUInteger result = [regex numberOfMatchesInString:fileName options:0 range:NSMakeRange(0, fileName.length)];
                if(result != 0) return YES;
            }
        }
    }
    return NO;
}

- (void)varClean {
    if (tableDataBusy) return;
    NSUInteger selected = [self selectedItemCount];
    if (selected == 0) return;

    NSString *title = [NSString stringWithFormat:Localized(@"Clean %lu items?"), (unsigned long)selected];
    UIAlertController *confirmation = [UIAlertController alertControllerWithTitle:title
                                                                           message:Localized(@"Selected files and folders will be deleted. This cannot be undone.")
                                                                    preferredStyle:UIAlertControllerStyleActionSheet];
    [confirmation addAction:[UIAlertAction actionWithTitle:Localized(@"Clean") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        if (tableDataBusy || [self selectedItemCount] == 0) return;
        [self performClean];
    }]];
    [confirmation addAction:[UIAlertAction actionWithTitle:Localized(@"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    UIPopoverPresentationController *popover = confirmation.popoverPresentationController;
    if (popover) {
        popover.sourceView = self.cleanActionButton;
        popover.sourceRect = self.cleanActionButton.bounds;
        popover.permittedArrowDirections = UIPopoverArrowDirectionDown;
    }
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)performClean
{
    if(tableDataBusy) return;

    UIAlertController* alert = [UIAlertController alertControllerWithTitle:Localized(@"Cleaning up...") message:@"" preferredStyle:UIAlertControllerStyleAlert];

    alert.modalInPresentation = YES;
    
    [self presentViewController:alert animated:YES completion:^{

        if(tableDataBusy) {
            [alert dismissViewControllerAnimated:YES completion:nil];
            return;
        }

        tableDataBusy = YES;
        
        NSLog(@"self.tableData=%@", self.tableData);
        
        NSArray* sourceData = [self.tableData copy];
        
        UIRefreshControl* refreshControl = self.tableView.refreshControl;
        [refreshControl beginRefreshing];

        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^
        {
            for(NSDictionary* group in sourceData)
            {
                for(NSDictionary* item in [group[@"items"] copy])
                {
                    if(![item[@"checked"] boolValue]) continue;
                    
                    NSLog(@"cleaning %@", item);
                    
                    @autoreleasepool
                    {
                        NSError* error = nil;
                        if(![NSFileManager.defaultManager removeItemAtPath:item[@"path"] error:&error])
                        {
                            NSLog(@"clean failed: %@", error);
                            if(geteuid()!=0 || getegid()!=0) {
                                BOOL RootUserRemoveItemAtPath(NSString* path);
                                if(!RootUserRemoveItemAtPath(item[@"path"])) {
                                    NSLog(@"RootUserRemoveItemAtPath fail: %@", item[@"path"]);
                                    continue;
                                }
                            } else {
                                continue;
                            }
                        }

                        // The worker waits while the main thread changes the shared model.
                        dispatch_sync(dispatch_get_main_queue(), ^
                        {
                            NSIndexPath* indexPath = [NSIndexPath indexPathForRow:[group[@"items"] indexOfObjectIdenticalTo:item]
                                                                      inSection:[self.tableData indexOfObjectIdenticalTo:group]];
                            
                            [group[@"items"] removeObject:item]; //delete source data first
                            
                            NSLog(@"indexPath=%@", indexPath);
                            [self.tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationLeft];
                        });
                    }
                }
            }

            dispatch_sync(dispatch_get_main_queue(), ^{
                alert.title = Localized(@"Rescanning files...");
                [refreshControl endRefreshing];
            });

            @autoreleasepool {
                NSMutableArray* newData = [self updateData:NO];
                dispatch_async(dispatch_get_main_queue(), ^{
                    self.tableData = newData;
                    [self refreshHero];
                    [self.tableView reloadData];
                    [alert dismissViewControllerAnimated:YES completion:^{
                        tableDataBusy = NO;
                    }];
                });
            }
        });
    }];
}

#pragma mark - Table view data source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    // NSLog(@"numberOfRowsInSection=%ld", self.tableData.count);
    return self.tableData.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSDictionary *groupData = self.tableData[section];
    NSArray *items = groupData[@"items"];
    // NSLog(@"numberOfRowsInSection=%ld %ld", (long)section, items.count);
    return items.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *groupData = self.tableData[section];
    return groupData[@"group"];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    NSDictionary *groupData = self.tableData[section];
    UIView *container = [UIView new];
    UILabel *label = [UILabel new];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = groupData[@"group"];
    label.font = [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleSubheadline];
    label.textColor = [groupData[@"error"] boolValue] ? RHTheme.dangerColor : RHTheme.secondaryTextColor;
    label.textAlignment = NSTextAlignmentLeft;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    UIButton *selectionButton = [UIButton buttonWithType:UIButtonTypeSystem];
    selectionButton.translatesAutoresizingMaskIntoConstraints = NO;
    selectionButton.tag = section;
    selectionButton.titleLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleSubheadline];
    selectionButton.titleLabel.adjustsFontForContentSizeCategory = YES;
    [selectionButton setTitle:Localized([self groupAtIndexHasAllItemsSelected:section] ? @"Deselect All" : @"Select All") forState:UIControlStateNormal];
    [selectionButton addTarget:self action:@selector(groupSelectButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:label];
    [container addSubview:selectionButton];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [label.trailingAnchor constraintLessThanOrEqualToAnchor:selectionButton.leadingAnchor constant:-8],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-6],
        [selectionButton.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
        [selectionButton.centerYAnchor constraintEqualToAnchor:label.centerYAnchor],
        [selectionButton.heightAnchor constraintGreaterThanOrEqualToConstant:28]
    ]];
    return container;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section { return 36; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RHVarCleanCell *cell = (RHVarCleanCell *)[tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    NSDictionary *groupData = self.tableData[indexPath.section];
    NSArray *items = groupData[@"items"];
    
    NSDictionary *item = items[indexPath.row];
    BOOL ignored = [item[@"ignored"] boolValue];
    UIColor *iconColor = [item[@"isFolder"] boolValue] ? RHTheme.accentColor : RHTheme.secondaryTextColor;
    cell.leadingIconView.image = [RHTheme tileImageWithSymbol:(item[@"symbol"] ?: @"doc.fill") color:iconColor size:32];
    cell.leadingIconView.alpha = ignored ? 0.4 : 1.0;
    cell.primaryLabel.text = item[@"name"];
    cell.primaryLabel.textColor = ignored ? RHTheme.tertiaryTextColor : RHTheme.textColor;
    cell.secondaryLabel.text = item[@"detail"];
    cell.secondaryLabel.hidden = [item[@"detail"] length] == 0;
    [cell setMinimumContentHeight:cell.secondaryLabel.hidden ? 56 : 64];
    ZFCheckbox *checkbox = cell.checkbox;
    [checkbox setSelected:[item[@"checked"] boolValue]];
    checkbox.lineColor = RHTheme.accentFillColor;
    [checkbox setNeedsLayout];
    [cell setTrailingAccessoryView:checkbox width:24];
    
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([cell isKindOfClass:RHGroupedCell.class]) [(RHGroupedCell *)cell rh_applyPositionInTableView:tableView indexPath:indexPath];
}

- (NSIndexPath *)indexPathForItemPath:(NSString *)path {
    for (NSInteger section = 0; section < (NSInteger)self.tableData.count; section++) {
        NSArray *items = self.tableData[section][@"items"];
        for (NSInteger row = 0; row < (NSInteger)items.count; row++) {
            if ([items[row][@"path"] isEqualToString:path]) {
                return [NSIndexPath indexPathForRow:row inSection:section];
            }
        }
    }
    return nil;
}

- (void)openPathInFilza:(NSString *)path {
    if (tableDataBusy || path.length == 0) return;
    NSString *encodedPath = [path stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet];
    NSURL *url = [NSURL URLWithString:[@"filza://view" stringByAppendingString:encodedPath]];
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)toggleSelectionForItemPath:(NSString *)path {
    if (tableDataBusy) return;
    NSIndexPath *indexPath = [self indexPathForItemPath:path];
    if (!indexPath) return;
    NSMutableDictionary *item = self.tableData[indexPath.section][@"items"][indexPath.row];
    item[@"checked"] = @(![item[@"checked"] boolValue]);
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:indexPath.section] withRowAnimation:UITableViewRowAnimationNone];
    [self refreshHero];
}

- (UIContextMenuConfiguration *)tableView:(UITableView *)tableView
contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath
                                    point:(CGPoint)point {
    if (tableDataBusy || indexPath.section >= self.tableData.count) return nil;
    NSArray *items = self.tableData[indexPath.section][@"items"];
    if (indexPath.row >= items.count) return nil;
    NSDictionary *item = items[indexPath.row];
    NSString *path = [item[@"path"] copy];
    BOOL checked = [item[@"checked"] boolValue];

    return [UIContextMenuConfiguration configurationWithIdentifier:path previewProvider:nil actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggestedActions) {
        if (tableDataBusy) return nil;
        UIAction *openAction = [UIAction actionWithTitle:Localized(@"Open in Filza") image:[UIImage systemImageNamed:@"folder"] identifier:nil handler:^(__kindof UIAction *action) {
            if (tableDataBusy) return;
            [self openPathInFilza:path];
        }];
        UIAction *copyAction = [UIAction actionWithTitle:Localized(@"Copy Path") image:[UIImage systemImageNamed:@"doc.on.doc"] identifier:nil handler:^(__kindof UIAction *action) {
            if (tableDataBusy) return;
            UIPasteboard.generalPasteboard.string = path;
        }];
        UIAction *selectionAction = [UIAction actionWithTitle:Localized(checked ? @"Deselect" : @"Select")
                                                        image:[UIImage systemImageNamed:@"checkmark.circle"]
                                                   identifier:nil
                                                      handler:^(__kindof UIAction *action) {
            if (tableDataBusy) return;
            [self toggleSelectionForItemPath:path];
        }];
        return [UIMenu menuWithTitle:@"" children:@[openAction, copyAction, selectionAction]];
    }];
}

- (UITargetedPreview *)tableView:(UITableView *)tableView
previewForHighlightingContextMenuWithConfiguration:(UIContextMenuConfiguration *)configuration {
    if (tableDataBusy || ![(NSObject *)configuration.identifier isKindOfClass:NSString.class]) return nil;
    NSIndexPath *indexPath = [self indexPathForItemPath:(NSString *)configuration.identifier];
    UITableViewCell *cell = indexPath ? [tableView cellForRowAtIndexPath:indexPath] : nil;
    if (!cell) return nil;
    UIPreviewParameters *parameters = [UIPreviewParameters new];
    parameters.backgroundColor = UIColor.clearColor;
    parameters.visiblePath = [UIBezierPath bezierPathWithRoundedRect:cell.bounds cornerRadius:16.0];
    return [[UITargetedPreview alloc] initWithView:cell parameters:parameters];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];//
    if(tableDataBusy) return;
    if (indexPath.section >= self.tableData.count) return;
    NSArray *items = self.tableData[indexPath.section][@"items"];
    if (indexPath.row >= items.count) return;
    NSMutableDictionary *item = items[indexPath.row];

    RHVarCleanCell *cell = (RHVarCleanCell *)[tableView cellForRowAtIndexPath:indexPath];
    ZFCheckbox *checkbox = cell.checkbox;
    BOOL newstate = ![item[@"checked"] boolValue];
    [checkbox setSelected:newstate animated:YES];
    item[@"checked"] = @(newstate);
    NSLog(@"select=%@", item);
    [self.selectionFeedbackGenerator selectionChanged];
    [self.selectionFeedbackGenerator prepare];
    [self refreshHero];
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView == self.tableView) [RHTheme updateNavigationBarOfController:self scrollView:scrollView];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [RHTheme updateNavigationBarOfController:self scrollView:self.tableView];
}

@end
