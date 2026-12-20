import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/models.dart';
import '../../../api_handler/apis/promo_submission_api.dart';
import '../../../components/sm_tab_bar.dart';
import '../../../model/promo_submission_model.dart';
import '../../../universal_components/app_buttons.dart';
import 'promo_submit_screen.dart';

/// Promo Credits: submit a video that promotes the app and follow its status.
class PromoCreditsScreen extends StatefulWidget {
  const PromoCreditsScreen({super.key});

  @override
  State<PromoCreditsScreen> createState() => _PromoCreditsScreenState();
}

class _PromoCreditsScreenState extends State<PromoCreditsScreen> {
  int _refreshKey = 0;

  Future<void> _openSubmit() async {
    final result = await Get.to(() => const PromoSubmitScreen());
    if (result == true && mounted) setState(() => _refreshKey++);
  }

  @override
  Widget build(BuildContext context) {
    const List<String> tabs = ['Active', 'Completed'];
    return DefaultTabController(
      length: tabs.length,
      child: AppScaffold(
        backgroundColor: AppColorConstants.backgroundColor,
        body: Column(
          children: [
            backNavigationBar(title: 'Promo Credits'),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColorConstants.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColorConstants.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BodyLargeText('Made a video about Connect to Friends?',
                      weight: TextWeight.semiBold),
                  const SizedBox(height: 6),
                  BodySmallText(
                    'Submit the link. If we approve it, we boost your video '
                    'for you. No cash payout, the boost is our thank-you.',
                    color: AppColorConstants.subHeadingTextColor,
                  ),
                  const SizedBox(height: 12),
                  AppThemeButton(
                      text: 'Submit a video',
                      height: 44,
                      onPress: _openSubmit),
                ],
              ),
            ),
            SMTabBar(tabs: tabs, canScroll: false),
            Expanded(
              child: TabBarView(
                children: [
                  _PromoList(key: ValueKey('a$_refreshKey'), type: 'ACTIVE'),
                  _PromoList(key: ValueKey('c$_refreshKey'), type: 'COMPLETED'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoList extends StatefulWidget {
  final String type;

  const _PromoList({super.key, required this.type});

  @override
  State<_PromoList> createState() => _PromoListState();
}

class _PromoListState extends State<_PromoList> {
  final ScrollController _scroll = ScrollController();
  List<PromoSubmission> _items = [];
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(refresh: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        !_loading &&
        _hasMore) {
      _load(refresh: false);
    }
  }

  Future<void> _load({required bool refresh}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
      if (mounted) setState(() => _loading = true);
    } else {
      if (mounted) setState(() => _loadingMore = true);
    }
    await PromoSubmissionApi.getMine(
        type: widget.type,
        page: _page,
        callback: (list, APIMetaData meta) {
          if (!mounted) return;
          setState(() {
            _items = refresh ? list : [..._items, ...list];
            _hasMore = meta.currentPage < meta.pageCount;
            _page = meta.currentPage + 1;
          });
        });
    if (mounted) {
      setState(() {
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 40),
            Center(
              child: BodyMediumText(
                widget.type == 'ACTIVE'
                    ? 'No videos in progress yet.'
                    : 'Nothing completed yet.',
                color: AppColorConstants.subHeadingTextColor,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: _items.length + (_loadingMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          return _PromoCard(item: _items[index]);
        },
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final PromoSubmission item;

  const _PromoCard({required this.item});

  Color _color() {
    switch (item.status) {
      case 'CAMPAIGN_RUNNING':
        return const Color(0xFF10B981);
      case 'COMPLETED':
        return const Color(0xFF3B82F6);
      case 'REJECTED':
        return const Color(0xFFEF4444);
      case 'PROCESSING':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  String _date(DateTime? d) {
    if (d == null) return '';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final Color c = _color();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColorConstants.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BodyLargeText(
                  '${PromoSubmission.platformLabel(item.platform)} · ${PromoSubmission.categoryLabel(item.category)}',
                  weight: TextWeight.semiBold,
                  maxLines: 2,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(item.statusLabel,
                    style: TextStyle(
                        color: c, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          BodySmallText(
            item.videoUrl,
            color: AppColorConstants.subHeadingTextColor,
            maxLines: 1,
          ),
          if (item.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            BodyMediumText(item.message),
          ],
          if (item.createdAt != null) ...[
            const SizedBox(height: 8),
            BodySmallText('Submitted ${_date(item.createdAt)}',
                color: AppColorConstants.subHeadingTextColor),
          ],
        ],
      ),
    );
  }
}
