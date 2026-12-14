#import "varCleanController.h"
#include "AppDelegate.h"
#import "ZFCheckbox.h"
#import "UIComponent/RHTheme.h"

// Read and written only on the main thread, by both refresh and clean.
static BOOL tableDataBusy = NO;

@interface varCleanController ()
@property (nonatomic, retain) NSMutableArray* tableData;
@property (nonatomic, strong) RHCardView *heroCard;
@property (nonatomic, strong) RHRingView *heroRing;
@property (nonatomic, strong) UILabel *heroTitleLabel;
@property (nonatomic, strong) UILabel *heroSelectedLabel;
@property (nonatomic, strong) UIButton *heroCleanButton;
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
    self.tableView.tableFooterView = [[UIView alloc] init];
    self.clearsSelectionOnViewWillAppear = NO;
    self.tableView.backgroundView = [[RHBackdropView alloc] initWithFrame:self.tableView.bounds];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.sectionHeaderTopPadding = 16;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 64;
    [self.tableView registerClass:RHListCell.class forCellReuseIdentifier:@"Cell"];
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 62, 0, 16);
    self.tableView.cellLayoutMarginsFollowReadableWidth = NO;
    
    [self setTitle:Localized(@"varClean")];
    
    UIBarButtonItem *button = [[UIBarButtonItem alloc] initWithTitle:Localized(@"SelectAll") style:UIBarButtonItemStylePlain target:self action:@selector(batchSelect)];
    self.navigationItem.rightBarButtonItem = button;
    
    self.tableData = [[NSMutableArray alloc] init];
    [self buildHeroHeader];
    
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
    self.heroCleanButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.heroCleanButton.backgroundColor = RHTheme.accentFillColor;
    self.heroCleanButton.tintColor = UIColor.whiteColor;
    self.heroCleanButton.layer.cornerRadius = 14;
    self.heroCleanButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.heroCleanButton.titleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline];
    self.heroCleanButton.titleLabel.adjustsFontForContentSizeCategory = YES;
    [self.heroCleanButton setTitle:Localized(@"Clean") forState:UIControlStateNormal];
    [self.heroCleanButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [self.heroCleanButton addTarget:self action:@selector(varClean) forControlEvents:UIControlEventTouchUpInside];
    self.heroCleanButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.heroRing.translatesAutoresizingMaskIntoConstraints = NO;
    self.heroCard.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.heroCard];
    [self.heroCard addSubview:self.heroRing];
    [self.heroCard addSubview:heroTextStack];
    [self.heroCard addSubview:self.heroCleanButton];
    [NSLayoutConstraint activateConstraints:@[
        [self.heroCard.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [self.heroCard.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-8],
        [self.heroRing.topAnchor constraintEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [self.heroRing.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:contentInset],
        [self.heroRing.widthAnchor constraintEqualToConstant:64],
        [self.heroRing.heightAnchor constraintEqualToConstant:64],
        [heroTextStack.leadingAnchor constraintEqualToAnchor:self.heroRing.trailingAnchor constant:14],
        [heroTextStack.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-contentInset],
        [heroTextStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [heroTextStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset],
        [heroTextStack.centerYAnchor constraintEqualToAnchor:self.heroRing.centerYAnchor],
        [self.heroCleanButton.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:contentInset],
        [self.heroCleanButton.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-contentInset],
        [self.heroCleanButton.topAnchor constraintEqualToAnchor:self.heroRing.bottomAnchor constant:16],
        [self.heroCleanButton.heightAnchor constraintEqualToConstant:48],
        [self.heroCleanButton.bottomAnchor constraintEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset]
    ]];
    self.tableView.tableHeaderView = container;
    [self refreshHero];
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

- (void)refreshHero {
    if (!self.heroRing) return;
    NSUInteger cleanable = [self cleanableItemCount];
    self.heroRing.valueLabel.text = [NSString stringWithFormat:@"%lu", (unsigned long)cleanable];
    self.heroRing.unitLabel.text = Localized(@"items");
    self.heroTitleLabel.text = [NSString stringWithFormat:Localized(@"%lu items cleanable"), (unsigned long)cleanable];
    self.heroSelectedLabel.text = [NSString stringWithFormat:Localized(@"%lu selected"), (unsigned long)[self selectedItemCount]];
    self.heroCleanButton.enabled = [self selectedItemCount] > 0;
    self.heroCleanButton.alpha = self.heroCleanButton.enabled ? 1.0 : 0.4;
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *header = self.tableView.tableHeaderView;
    if (!header) return;
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    header.frame = CGRectMake(0, 0, width, header.frame.size.height);
    CGSize fitting = [header systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                         withHorizontalFittingPriority:UILayoutPriorityRequired
                               verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    if (fabs(header.frame.size.height - fitting.height) > 0.5) {
        header.frame = CGRectMake(0, 0, width, fitting.height);
        self.tableView.tableHeaderView = header;
    }
}

- (void)batchSelect {
    if(tableDataBusy) return;
    int selected = 0;
    for(NSDictionary* group in self.tableData) {
        for(NSMutableDictionary* item in group[@"items"]) {
            if(![item[@"checked"] boolValue] && ![item[@"ignored"] boolValue]) {
                item[@"checked"] = @YES;
                selected++;
            }
        }
    }
    if(selected==0) for(NSDictionary* group in self.tableData) {
        for(NSMutableDictionary* item in group[@"items"]) {
            if([item[@"checked"] boolValue]) {
                item[@"checked"] = @NO;
            }
        }
    }
    [self.tableView reloadData];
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

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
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

- (void)varClean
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
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-6]
    ]];
    return container;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section { return 32; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RHListCell *cell = (RHListCell *)[tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    NSDictionary *groupData = self.tableData[indexPath.section];
    NSArray *items = groupData[@"items"];
    
    NSDictionary *item = items[indexPath.row];
    NSString *iconText = [item[@"isFolder"] boolValue] ? @"🗂️" : @"📄";
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(32, 32), NO, 0);
    NSDictionary *iconAttributes = @{NSFontAttributeName:[UIFont systemFontOfSize:26]};
    CGSize iconSize = [iconText sizeWithAttributes:iconAttributes];
    [iconText drawAtPoint:CGPointMake((32 - iconSize.width) / 2, (32 - iconSize.height) / 2) withAttributes:iconAttributes];
    cell.leadingIconView.image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    cell.primaryLabel.text = item[@"name"];
    cell.primaryLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
    cell.primaryLabel.textColor = RHTheme.textColor;
    cell.secondaryLabel.text = item[@"detail"];
    cell.secondaryLabel.hidden = [item[@"detail"] length] == 0;
    cell.secondaryLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    cell.secondaryLabel.textColor = RHTheme.secondaryTextColor;
    [cell setMinimumContentHeight:cell.secondaryLabel.hidden ? 56 : 64];
    if([item[@"ignored"] boolValue]) {
        cell.primaryLabel.textColor = RHTheme.tertiaryTextColor;
    }
    ZFCheckbox *checkbox = [[ZFCheckbox alloc] initWithFrame:CGRectMake(0, 0, 24, 24)];
    checkbox.userInteractionEnabled = FALSE; //passthrough to didSelectRowAtIndexPath
    [checkbox setSelected:[item[@"checked"] boolValue]];
    checkbox.lineColor = RHTheme.accentFillColor;
    [checkbox setNeedsLayout];
    checkbox.backgroundColor = UIColor.clearColor;
    [cell setTrailingAccessoryView:checkbox width:24];
    [NSLayoutConstraint activateConstraints:@[
        [checkbox.widthAnchor constraintEqualToConstant:24],
        [checkbox.heightAnchor constraintEqualToConstant:24]
    ]];
    
    for (UIGestureRecognizer *existing in [cell.contentView.gestureRecognizers copy]) {
        if ([existing isKindOfClass:UILongPressGestureRecognizer.class]) [cell.contentView removeGestureRecognizer:existing];
    }
    UILongPressGestureRecognizer *gest = [[UILongPressGestureRecognizer alloc]
                                          initWithTarget:self action:@selector(cellLongPress:)];
    [cell.contentView addGestureRecognizer:gest];
    gest.view.tag = indexPath.row | indexPath.section<<32;
    gest.minimumPressDuration = 1;
    
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    UIBackgroundConfiguration *base = [UIBackgroundConfiguration listGroupedCellConfiguration];
    base.backgroundColor = RHTheme.cardColor;
    base.visualEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    base.cornerRadius = RHTheme.cardCornerRadius;
    cell.configurationUpdateHandler = ^(UITableViewCell *updatedCell, UICellConfigurationState *state) {
        UIBackgroundConfiguration *background = [base updatedConfigurationForState:state];
        if (state.isHighlighted || state.isSelected) {
            background.backgroundColor = [RHTheme.accentColor colorWithAlphaComponent:0.12];
            background.visualEffect = nil;
        }
        updatedCell.backgroundConfiguration = background;
    };
    [cell setNeedsUpdateConfiguration];
}

- (void)cellLongPress:(UIGestureRecognizer *)recognizer
{
    if (recognizer.state == UIGestureRecognizerStateBegan)
    {
        long tag = recognizer.view.tag;
        NSIndexPath* indexPath = [NSIndexPath indexPathForRow:tag&0xFFFFFFFF inSection:tag>>32];
        
        NSDictionary *groupData = self.tableData[indexPath.section];
        NSArray *items = groupData[@"items"];
        NSMutableDictionary *item = items[indexPath.row];
        NSLog(@"open item %@", item);
        NSURL* url = [NSURL URLWithString:[@"filza://view" stringByAppendingString:
                                           [item[@"path"] stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]] ];
        
        NSLog(@"open url %@", url);
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        UIPasteboard.generalPasteboard.string = item[@"path"];
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];//
    if(tableDataBusy) return;
    
    UITableViewCell *cell = [tableView cellForRowAtIndexPath:indexPath];
    RHListCell *listCell = (RHListCell *)cell;
    ZFCheckbox *checkbox = (ZFCheckbox *)listCell.accessoryContainer.subviews.firstObject;
    
    BOOL newstate = !checkbox.selected;
    
    [checkbox setSelected:newstate animated:YES];
    
    NSDictionary *groupData = self.tableData[indexPath.section];
    NSArray *items = groupData[@"items"];
    NSMutableDictionary *item = items[indexPath.row];
    item[@"checked"] = @(newstate);
    NSLog(@"select=%@", item);
    [self refreshHero];
}
@end
