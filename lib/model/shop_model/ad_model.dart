import 'package:image_picker/image_picker.dart';
import '../user_model.dart';

class AdModel {
  Location? locations;
  int? id;
  String? statusText;
  String? reviewNote;
  int? isFavorite;
  List<String> images = [];
  int? subCategoryId;
  int? brandId;
  UserModel? user;
  int? packageBannerId;
  int? isBannerAd;
  String? price;
  String? currency;
  String? categoryName;
  int featured = 0;
  int? categoryId;
  String? description;
  int? isReported;
  int? status;
  String? title;
  String? subCategoryName;
  int? view;
  int? userId;
  int? createdAt;
  int? isDeal;
  double? dealPrice;
  String? phone;
  String? address;

  // marketplace (seller products)
  int stock = 1;
  double deliveryFeeInside = 0;
  double deliveryFeeOutside = 0;
  int soldCount = 0; // finished orders (quantity)
  int campaignId = 0; // > 0 when this product is shown as Sponsored
  int? dealEnd; // deal end, epoch seconds
  double? priceMin; // cheapest in-stock variant (variable products)
  double? priceMax; // dearest in-stock variant
  bool allowWallet = true;
  bool allowCod = true;
  bool isShopProduct = false;
  double ratingAvg = 0;
  int ratingCount = 0;
  int sellerId = 0;

  late List<XFile> pickedImages = [];

  bool isThirdPartyAds = false;

  AdModel({
    this.id,
    this.locations,
    this.statusText,
    this.reviewNote,
    this.isFavorite,
    required this.images,
    this.subCategoryId,
    this.user,
    this.packageBannerId,
    this.isBannerAd,
    this.price,
    this.currency,
    this.categoryName,
    this.featured = 0,
    this.categoryId,
    this.description,
    this.isReported,
    this.status,
    this.title,
    this.subCategoryName,
    this.view,
    this.userId,
    this.createdAt,
    this.isDeal,
    this.dealPrice,
    this.phone,
  });

  factory AdModel.fromJson(Map<String, dynamic> json) {
    return AdModel(
      locations: json["locations"] == null
          ? null
          : Location?.fromJson(json["locations"]),
      id: json["id"],
      statusText: json["status_text"],
      reviewNote: json["review_note"]?.toString(),
      isFavorite: json["is_favorite"] ?? 1,
      images: json["images"] == null
          ? []
          : List<String>.from(json["images"].map((x) => x)),
      subCategoryId: json["sub_category_id"],
      user: json["user"] == null ? null : UserModel?.fromJson(json["user"]),
      packageBannerId: json["package_banner_id"],
      isBannerAd: json["is_banner_ad"],
      price: json["price"],
      currency: json["currency"],
      categoryName: json["cateogry_name"],
      featured: json["featured"],
      categoryId: json["category_id"],
      description: json["description"],
      isReported: json["is_reported"],
      status: json["status"],
      title: json["title"],
      subCategoryName: json["sub_cateogry_name"],
      view: json["view"],
      userId: json["user_id"],
      createdAt: json["created_at"],
      isDeal: json["is_deal"],
      dealPrice: json["deal_price"],
      phone: json["phone"],
    )
      ..stock = int.tryParse('${json["stock"] ?? 1}') ?? 1
      ..deliveryFeeInside =
          double.tryParse('${json["delivery_fee_inside"] ?? 0}') ?? 0
      ..deliveryFeeOutside =
          double.tryParse('${json["delivery_fee_outside"] ?? 0}') ?? 0
      ..allowWallet = '${json["allow_wallet"] ?? 1}' != '0'
      ..allowCod = '${json["allow_cod"] ?? 1}' != '0'
      ..campaignId = int.tryParse('${json["campaign_id"] ?? 0}') ?? 0
      ..isShopProduct = '${json["is_shop_product"] ?? 0}' == '1'
      ..ratingAvg = double.tryParse('${json["rating_avg"] ?? 0}') ?? 0
      ..ratingCount = int.tryParse('${json["rating_count"] ?? 0}') ?? 0
      ..sellerId = int.tryParse('${json["seller_id"] ?? 0}') ?? 0
      ..soldCount = int.tryParse('${json["sold_count"] ?? 0}') ?? 0
      ..dealEnd = _epoch(json["deal_end_date"])
      ..priceMin = double.tryParse('${json["price_min"] ?? ''}')
      ..priceMax = double.tryParse('${json["price_max"] ?? ''}');
  }

  Map<String, dynamic> toJson() => {
        "category_id": categoryId,
        "sub_category_id": subCategoryId,
        "title": title,
        "description": description,
        "price": price,
        "locations": [
          {
            "country_id": "0",
            "country_name": "",
            "state_name": "",
            "state_id": "0",
            "city_id": "0",
            "city_name": "",
            "latitude": "",
            "longitude": "",
            "custom_location": address
          }
        ],
        "images": List<dynamic>.from((images).map((x) => x.split('/').last)),
        "phone": phone,
        "featured": featured.toString() ,
        "currency": currency,
        "stock": stock,
        "delivery_fee_inside": deliveryFeeInside,
        "delivery_fee_outside": deliveryFeeOutside,
        "allow_wallet": allowWallet ? 1 : 0,
        "allow_cod": allowCod ? 1 : 0,
      };

  bool canEdit() {
    if (statusText == "Active" || statusText == "Pending") {
      return true;
    }
    return false;
  }

  double get priceDoubleValue {
    return double.parse(price!);
  }

  String get actualPriceString {
    return '\$ $price';
  }

  String get dealPriceString {
    // return (currency ?? '\$') + ' ' + dealPrice.toString();
    return '\$ $dealPrice';
  }

  static int? _epoch(dynamic v) {
    if (v == null) return null;
    final n = int.tryParse('$v');
    if (n != null) return n > 0 ? n : null;
    final d = DateTime.tryParse('$v');
    return d == null ? null : d.millisecondsSinceEpoch ~/ 1000;
  }

  bool get isNew {
    final c = createdAt;
    if (c == null || !isShopProduct) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now - c >= 0 && now - c < 7 * 86400;
  }

  bool get bestSeller => isShopProduct && soldCount >= 50;
  String? get soldLabel => isShopProduct && soldCount >= 10 ? '$soldCount sold' : null;

  /// "Ends in 2d 4h" while a discount is running and ends within 30 days.
  String? get dealCountdown {
    if (isDeal != 1 || dealEnd == null) return null;
    final left = dealEnd! - DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (left <= 0 || left > 30 * 86400) return null;
    final d = left ~/ 86400, h = (left % 86400) ~/ 3600, m = (left % 3600) ~/ 60;
    if (d > 0) return 'Ends in ${d}d ${h}h';
    if (h > 0) return 'Ends in ${h}h ${m}m';
    return 'Ends in ${m}m';
  }

  /// Variable product whose options have different prices.
  bool get hasRange => isShopProduct && priceMin != null && priceMax != null && priceMax! > priceMin! + 0.004;

  /// Shop product with no delivery charge at all.
  bool get freeDelivery => isShopProduct && deliveryFeeInside <= 0 && deliveryFeeOutside <= 0;

  String get priceRangeString {
    String f(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return '${currency ?? '\$'} ${f(priceMin ?? 0)} – ${f(priceMax ?? 0)}';
  }

  String get finalPriceString {
    if (isDeal != 1) {
      return '${currency ?? '\$'} $price';
    } else {
      return '${currency ?? '\$'} $dealPrice';
    }
  }

  bool get isSold {
    return status == 4;
  }

  bool get isDeleted {
    return status == 0;
  }
}

class Location {
  Location({
    this.id,
    this.countryId,
    this.stateId,
    this.countryName,
    this.longitude,
    this.customLocation,
    this.userId,
    this.type,
    this.stateName,
    this.cityId,
    this.latitude,
    this.createdAt,
    this.cityName,
    this.adId,
    this.status,
  });

  int? id;
  int? countryId;
  int? stateId;
  String? countryName;
  String? longitude;
  String? customLocation;
  int? userId;
  int? type;
  String? stateName;
  int? cityId;
  String? latitude;
  int? createdAt;
  String? cityName;
  int? adId;
  int? status;

  factory Location.fromJson(Map<String, dynamic> json) => Location(
        id: json["id"],
        countryId: json["country_id"],
        stateId: json["state_id"],
        countryName: json["country_name"],
        longitude: json["longitude"],
        customLocation: json["custom_location"],
        userId: json["user_id"],
        type: json["type"],
        stateName: json["state_name"],
        cityId: json["city_id"],
        latitude: json["latitude"],
        createdAt: json["created_at"],
        cityName: json["city_name"],
        adId: json["ad_id"],
        status: json["status"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "country_id": countryId,
        "state_id": stateId,
        "country_name": countryName,
        "longitude": longitude,
        "custom_location": customLocation,
        "user_id": userId,
        "type": type,
        "state_name": stateName,
        "city_id": cityId,
        "latitude": latitude,
        "created_at": createdAt,
        "city_name": cityName,
        "ad_id": adId,
        "status": status,
      };
}
