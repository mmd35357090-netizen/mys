import 'package:intl/intl.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/api_wrapper.dart';
import 'package:foap/api_handler/apis/coin_history_api.dart';
import 'package:foap/components/user_card.dart';
import 'package:foap/model/coin_history_model.dart';
import 'package:foap/model/gift_model.dart';
import 'package:foap/helper/enum.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Gifts of the user: received (who sent what) and sent (coins spent on gifts).
class ReceivedGiftsList extends StatefulWidget {
  const ReceivedGiftsList({super.key});

  @override
  State<ReceivedGiftsList> createState() => _ReceivedGiftsListState();
}

class _ReceivedGiftsListState extends State<ReceivedGiftsList> {
  final ScrollController _scroll = ScrollController();
  final List<ReceivedGiftModel> _received = [];
  final List<CoinHistoryEntry> _sent = [];
  bool _tabReceived = true;
  int _page = 1;
  bool _loading = false;
  bool _more = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
        _load();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload({bool? received}) async {
    setState(() {
      if (received != null) _tabReceived = received;
      _received.clear();
      _sent.clear();
      _page = 1;
      _more = true;
      _failed = false;
    });
    await _load();
  }

  Future<void> _load() async {
    if (_loading || !_more) return;
    setState(() => _loading = true);
    final bool forReceived = _tabReceived;
    try {
      if (forReceived) {
        final r = await ApiWrapper().getApi(
            url:
                'gifts/recieved-gift?expand=giftDetail,senderDetail&page=$_page');
        if (!mounted || forReceived != _tabReceived) return;
        if (r?.success == true && r!.data['gift'] != null) {
          final List items = r.data['gift']['items'] ?? [];
          final meta = r.data['gift']['_meta'] ?? {};
          setState(() {
            for (final x in items) {
              try {
                _received.add(ReceivedGiftModel.fromJson(x));
              } catch (_) {}
            }
            _more = (meta['currentPage'] ?? 1) < (meta['pageCount'] ?? 1);
            _page += 1;
          });
        } else {
          setState(() {
            _failed = true;
            _more = false;
          });
        }
      } else {
        await CoinHistoryApi.getHistory(
            filter: 'spent',
            page: _page,
            resultCallback: (summary, items, meta) {
              if (!mounted || forReceived != _tabReceived) return;
              setState(() {
                _sent.addAll(items
                    .where((e) => e.title.toLowerCase().contains('gift')));
                _more = meta.currentPage < meta.pageCount;
                _page += 1;
              });
            },
            errorCallback: () {
              if (mounted) {
                setState(() {
                  _failed = true;
                  _more = false;
                });
              }
            });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _date(int ts) {
    if (ts <= 0) return '';
    return DateFormat('MMM dd, yyyy  hh:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(ts * 1000));
  }

  Widget _chip(bool received, String label) {
    final bool on = _tabReceived == received;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label,
            style: TextStyle(
                color: on ? Colors.white : AppColorConstants.mainTextColor,
                fontWeight: FontWeight.w600)),
        selected: on,
        selectedColor: AppColorConstants.themeColor,
        onSelected: (_) {
          if (!on) _reload(received: received);
        },
      ),
    );
  }

  BoxDecoration get _cardDeco => BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
            width: 0.6),
      );

  Widget _receivedRow(ReceivedGiftModel g) {
    final String where = g.source == GiftSource.post
        ? 'Sent on post'
        : g.source == GiftSource.live
            ? 'Sent on live'
            : 'Sent on profile';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodySmallText(where, color: AppColorConstants.subHeadingTextColor),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: UserInfo(model: g.sender)),
              CachedNetworkImage(
                  imageUrl: g.giftDetail.logo, height: 28, width: 28),
              const SizedBox(width: 12),
              BodyLargeText('+ ${g.giftDetail.coins}',
                  weight: TextWeight.bold, color: AppColorConstants.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sentRow(CoinHistoryEntry e) {
    final Color color = AppColorConstants.red;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco,
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.card_giftcard, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BodyLargeText(e.title, weight: TextWeight.medium),
                BodySmallText(_date(e.createdAt),
                    color: AppColorConstants.subHeadingTextColor),
              ],
            ),
          ),
          BodyLargeText('- ${e.coin}', weight: TextWeight.bold, color: color),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalReceived =
        _received.fold(0, (int a, g) => a + g.giftDetail.coins);
    final int totalSent = _sent.fold(0, (int a, e) => a + e.coin);
    final bool empty = _tabReceived ? _received.isEmpty : _sent.isEmpty;
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: giftsReceivedString.tr),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _reload(),
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding,
                    16, DesignConstants.horizontalPadding, 40),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColorConstants.cardColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: AppColorConstants.themeColor
                              .withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BodySmallText(
                            _tabReceived ? 'Gifts received' : 'Gifts sent',
                            color: AppColorConstants.subHeadingTextColor),
                        const SizedBox(height: 4),
                        Heading3Text(
                            _tabReceived
                                ? '${_received.length}'
                                : '${_sent.length}',
                            weight: TextWeight.bold,
                            color: AppColorConstants.themeColor),
                        const SizedBox(height: 6),
                        BodySmallText(
                            _tabReceived
                                ? 'Coins: $totalReceived'
                                : 'Coins: $totalSent',
                            color: AppColorConstants.subHeadingTextColor),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [_chip(true, 'Received'), _chip(false, 'Sent')]),
                  const SizedBox(height: 8),
                  if (empty && !_loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                          child: BodyLargeText(
                              _failed ? pleaseTryAgainString.tr : noDataString.tr,
                              textAlign: TextAlign.center)),
                    ),
                  if (_tabReceived)
                    for (final g in _received) _receivedRow(g)
                  else
                    for (final e in _sent) _sentRow(e),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
