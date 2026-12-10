#import "SettingsUI420.h"
#import "Config420.h"
#import "TargetResolver420.h"
#import "LyricsEngine420.h"
#import "LiquidGlass420.h"
#import "Swizzle420.h"

@interface SettingsViewController420 () <UISearchResultsUpdating>
@property (nonatomic, strong) NSArray<NSString *> *categories;
@property (nonatomic, strong) NSDictionary<NSString *, NSArray<FeatureDescriptor420 *> *> *grouped;
@property (nonatomic, copy) NSString *searchQuery;
@end

@implementation SettingsViewController420

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"420 Settings";
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:1.0];

    UISearchController *sc = [[UISearchController alloc] initWithSearchResultsController:nil];
    sc.searchResultsUpdater = self;
    sc.obscuresBackgroundDuringPresentation = NO;
    sc.searchBar.placeholder = @"Search 420 features...";
    self.navigationItem.searchController = sc;

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(closeTapped)];
    [self rebuildGroups];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)rebuildGroups {
    NSMutableArray<NSString *> *cats = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSMutableArray<FeatureDescriptor420 *> *> *map = [NSMutableDictionary dictionary];

    NSString *q = self.searchQuery.lowercaseString;
    for (FeatureDescriptor420 *d in Config420.shared.allFeatureDescriptors) {
        if (q.length > 0 &&
            ![d.title.lowercaseString containsString:q] &&
            ![d.subtitle.lowercaseString containsString:q] &&
            ![d.category.lowercaseString containsString:q]) {
            continue;
        }
        if (!map[d.category]) {
            map[d.category] = [NSMutableArray array];
            [cats addObject:d.category];
        }
        [map[d.category] addObject:d];
    }
    self.categories = cats;
    self.grouped = map;
    [self.tableView reloadData];
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    self.searchQuery = searchController.searchBar.text ?: @"";
    [self rebuildGroups];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.categories.count + 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section < (NSInteger)self.categories.count) return self.categories[section];
    return @"Tools & Runtime Diagnostics";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section < (NSInteger)self.categories.count) {
        return (NSInteger)self.grouped[self.categories[section]].count;
    }
    return 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == (NSInteger)self.categories.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Test Custom Lyrics API Key";
                cell.detailTextLabel.text = @"Send live probe request to configured endpoint";
                break;
            case 1:
                cell.textLabel.text = @"Open Fullscreen Lyrics";
                cell.detailTextLabel.text = @"Launch Apple Music synced lyrics view";
                break;
            case 2:
                cell.textLabel.text = @"Runtime Hook Diagnostics";
                cell.detailTextLabel.text = [NSString stringWithFormat:@"Blocked: %lu | Patched: %lu",
                                             (unsigned long)TargetResolver420.shared.blockedRequestsCount,
                                             (unsigned long)TargetResolver420.shared.patchedResponsesCount];
                break;
            case 3:
                cell.textLabel.text = @"Copy Config JSON";
                cell.detailTextLabel.text = @"Export all 420 settings to clipboard";
                break;
            default:
                cell.textLabel.text = @"Reset All 420 Defaults";
                cell.textLabel.textColor = [UIColor systemRedColor];
                cell.detailTextLabel.text = @"Restore factory settings";
                break;
        }
        return cell;
    }

    FeatureDescriptor420 *d = self.grouped[self.categories[indexPath.section]][indexPath.row];
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text = d.title;
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.selectionStyle = (d.type == FeatureTypeBool) ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleDefault;

    if (d.type == FeatureTypeBool) {
        cell.detailTextLabel.text = d.subtitle;
        UISwitch *sw = [[UISwitch alloc] init];
        sw.on = [Config420.shared boolForKey:d.key];
        sw.onTintColor = ColorFromHex420(Config420.shared.appleMusicAccentHex, [UIColor systemPinkColor]);
        sw.accessibilityIdentifier = d.key;
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (d.type == FeatureTypeFloat) {
        float val = [Config420.shared floatForKey:d.key];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ (%.2f)", d.subtitle, val];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        NSString *val = [Config420.shared stringForKey:d.key];
        NSString *display = [d.key isEqualToString:@"lyricsApiKey"] && val.length > 4
            ? [NSString stringWithFormat:@"••••%@", [val substringFromIndex:val.length - 4]]
            : (val.length > 0 ? val : @"(empty)");
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ — %@", display, d.subtitle];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}

- (void)switchChanged:(UISwitch *)sw {
    if (sw.accessibilityIdentifier.length > 0) {
        [Config420.shared setBool:sw.isOn forKey:sw.accessibilityIdentifier];
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == (NSInteger)self.categories.count) {
        [self handleActionRow:indexPath.row];
        return;
    }

    FeatureDescriptor420 *d = self.grouped[self.categories[indexPath.section]][indexPath.row];
    if (d.type == FeatureTypeString || d.type == FeatureTypeFloat) {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:d.title
                                                                    message:d.subtitle
                                                             preferredStyle:UIAlertControllerStyleAlert];
        [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
            if (d.type == FeatureTypeFloat) {
                tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
                tf.text = [NSString stringWithFormat:@"%.2f", [Config420.shared floatForKey:d.key]];
            } else {
                tf.text = [Config420.shared stringForKey:d.key];
                tf.autocorrectionType = UITextAutocorrectionTypeNo;
                tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
            }
        }];
        [ac addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [ac addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            NSString *txt = ac.textFields.firstObject.text ?: @"";
            if (d.type == FeatureTypeFloat) {
                float v = MAX(d.minValue, MIN(d.maxValue, txt.floatValue));
                [Config420.shared setFloat:v forKey:d.key];
            } else {
                [Config420.shared setString:txt forKey:d.key];
                if ([d.key hasPrefix:@"lyrics"]) [LyricsEngine420.shared clearCache];
            }
            [self.tableView reloadData];
        }]];
        [self presentViewController:ac animated:YES completion:nil];
    }
}

- (void)handleActionRow:(NSInteger)row {
    if (row == 0) {
        [LyricsEngine420.shared testAPIKeyWithCompletion:^(BOOL ok, NSString *summary) {
            [self showAlertTitle:(ok ? @"API Key OK" : @"API Key Check") message:summary];
        }];
    } else if (row == 1) {
        [self dismissViewControllerAnimated:YES completion:^{
            [AppleMusicShell420.shared presentLyrics];
        }];
    } else if (row == 2) {
        NSMutableString *report = [NSMutableString string];
        for (HookRecord420 *r in TargetResolver420.shared.hookRecords) {
            NSString *st = (r.status == HookStatusActive) ? @"ACTIVE" : @"UNRESOLVED";
            [report appendFormat:@"[%@] %@\nClass: %@\n%@\n\n", st, r.name, r.targetClass, r.detail];
        }
        NSArray<NSString *> *logs = RecentLogs420();
        if (logs.count > 0) {
            [report appendString:@"--- Recent Logs ---\n"];
            NSUInteger start = logs.count > 12 ? logs.count - 12 : 0;
            for (NSUInteger i = start; i < logs.count; i++) {
                [report appendFormat:@"%@\n", logs[i]];
            }
        }
        [self showAlertTitle:@"420 Runtime Diagnostics" message:report];
    } else if (row == 3) {
        [UIPasteboard generalPasteboard].string = [Config420.shared exportJSON];
        [self showAlertTitle:@"Exported" message:@"420 configuration JSON copied to clipboard."];
    } else if (row == 4) {
        [Config420.shared resetDefaults];
        [LyricsEngine420.shared clearCache];
        [self.tableView reloadData];
    }
}

- (void)showAlertTitle:(NSString *)title message:(NSString *)msg {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

@end
