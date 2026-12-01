import 'dart:convert';
import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../helper/enum.dart';
import '../helper/enum_linking.dart';
import '../helper/localization_strings.dart';
import '../main.dart';
import '../screens/login_sign_up/login_screen.dart';
import '../util/shared_prefs.dart';
import 'network_constant.dart';
export 'network_constant.dart';
import 'package:foap/components/loader.dart';

class ApiResponse {
  bool? success;
  dynamic data;
  String? message;

  ApiResponse();

  factory ApiResponse.fromJson(dynamic json) {
    ApiResponse model = ApiResponse();
    model.success = json['status'] == 200;
    model.data = json['data'];
    model.message = json['message'];

    if (json['status'] == 401) {
      // go to login
      if (isAnyPageInStack) {
        Get.offAll(() => const LoginScreen());
      }
    }

    if (model.success != true &&
        model.data != null &&
        model.message?.isEmpty == true) {
      var errors = model.data['errors'];
      if (errors != null) {
        var messages = model.data['errors']['message'];
        if (messages != null) {
          model.message = (messages as List).first;
        } else {
          if (model.data['errors'] is Map) {
            List errors = (model.data['errors'] as Map).values.first;
            model.message = errors.first;
          }
        }
      }
    }

    return model;
  }
}

class ApiWrapper {
  final JsonDecoder _decoder = const JsonDecoder();

  Future<ApiResponse?> _getApiWithoutTokenRaw({required String url}) async {
    String urlString = '${NetworkConstantsUtil.baseUrl}$url';

    // final connectivityResult = await (Connectivity().checkConnectivity());
    //
    // if (!connectivityResult.contains(ConnectivityResult.none)) {
    return http
        .get(Uri.parse(urlString))
        .then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);
      Loader.dismiss();
      SharedPrefs()
          .setApiResponse(url: urlString, response: response.body);

      return ApiResponse.fromJson(data);
    });
    // } else {
    //   Loader.dismiss();
    //   String? cachedResponse =
    //       await SharedPrefs().getCachedApiResponse(url: urlString);
    //
    //   if (cachedResponse != null) {
    //     dynamic data = _decoder.convert(cachedResponse);
    //     return ApiResponse.fromJson(data);
    //   }
    // }
    //return null;
  }

  Future<ApiResponse?> _getApiRaw({required String url}) async {
    String? authKey = await SharedPrefs().getAuthorizationKey();
    String urlString = '${NetworkConstantsUtil.baseUrl}$url';
    // final connectivityResult = await (Connectivity().checkConnectivity());
    //
    // if (!connectivityResult.contains(ConnectivityResult.none)) {
    return http.get(Uri.parse(urlString), headers: {
      "Authorization": "Bearer ${authKey!}"
    }).then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);
      Loader.dismiss();
      SharedPrefs()
          .setApiResponse(url: urlString, response: response.body);

      return ApiResponse.fromJson(data);
    });
    // } else {
    //   Loader.dismiss();
    //   String? cachedResponse =
    //       await SharedPrefs().getCachedApiResponse(url: urlString);
    //
    //   if (cachedResponse != null) {
    //     dynamic data = _decoder.convert(cachedResponse);
    //     return ApiResponse.fromJson(data);
    //   }
    // }
    //return null;
  }

  Future<ApiResponse?> _postApiRaw(
      {required String url, required dynamic param}) async {
    String? authKey = await SharedPrefs().getAuthorizationKey();

    String urlString = '${NetworkConstantsUtil.baseUrl}$url';
    // final connectivityResult = await (Connectivity().checkConnectivity());
    // if (connectivityResult.contains(ConnectivityResult.none)) {
    //   return null;
    // }

    return http.post(Uri.parse(urlString),
        body: jsonEncode(param),
        headers: {
          "Authorization": "Bearer ${authKey!}",
          'Content-Type': 'application/json'
        }).then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);

      return ApiResponse.fromJson(data);
    });
  }

  Future<ApiResponse?> _putApiRaw(
      {required String url, required dynamic param}) async {
    String? authKey = await SharedPrefs().getAuthorizationKey();
    Loader.show(status: loadingString.tr);

    return http.put(Uri.parse('${NetworkConstantsUtil.baseUrl}$url'),
        body: jsonEncode(param),
        headers: {
          "Authorization": "Bearer ${authKey!}",
          'Content-Type': 'application/json'
        }).then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);
      // print(data);
      Loader.dismiss();

      return ApiResponse.fromJson(data);
    });
  }

  Future<ApiResponse?> _deleteApiRaw({required String url}) async {
    String? authKey = await SharedPrefs().getAuthorizationKey();
    Loader.show(status: loadingString.tr);

    return http.delete(Uri.parse('${NetworkConstantsUtil.baseUrl}$url'),
        headers: {
          "Authorization": "Bearer $authKey",
          'Content-Type': 'application/json'
        }).then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);
      Loader.dismiss();
      return ApiResponse.fromJson(data);
    });
  }

  Future<ApiResponse?> _postApiWithoutTokenRaw(
      {required String url, required dynamic param}) async {
    return http
        .post(Uri.parse('${NetworkConstantsUtil.baseUrl}$url'),
            body: param)
        .then((http.Response response) async {
      dynamic data = _decoder.convert(response.body);
      return ApiResponse.fromJson(data);
    });
  }

  Future<ApiResponse?> _multipartImageUploadRaw(
      {required String url, required Uint8List imageFileData}) async {
    Loader.show(status: loadingString.tr);

    String? authKey = await SharedPrefs().getAuthorizationKey();
    var postUri = Uri.parse('${NetworkConstantsUtil.baseUrl}$url');
    var request = http.MultipartRequest("POST", postUri);
    request.headers.addAll({"Authorization": "Bearer ${authKey!}"});

    request.files.add(http.MultipartFile.fromBytes(
        'imageFile', imageFileData,
        filename: '${DateTime.now().toIso8601String()}.jpg',
        contentType: MediaType('image', 'jpg')));

    return request.send().then((response) async {
      final respStr = await response.stream.bytesToString();
      Loader.dismiss();

      dynamic data = _decoder.convert(respStr);

      return ApiResponse.fromJson(data);
    });
  }

  Future<ApiResponse?> _uploadFileRaw(
      {required String file,
      required UploadMediaType type,
      required GalleryMediaType mediaType,
      required String url,
      bool showLoader = true,
      void Function(int sent, int total)? onProgress}) async {
    if (showLoader) {
      Loader.show(status: loadingString.tr);
    }
    String? authKey = await SharedPrefs().getAuthorizationKey();

    var request = http.MultipartRequest(
        'POST', Uri.parse('${NetworkConstantsUtil.baseUrl}$url'));
    request.headers.addAll({"Authorization": "Bearer ${authKey!}"});
    request.fields.addAll({'type': uploadMediaTypeId(type).toString()});
    if (mediaType == GalleryMediaType.video) {
      request.files.add(await http.MultipartFile.fromPath(
          'mediaFile', file,
          contentType: MediaType('video', 'mp4')));
    } else if (mediaType == GalleryMediaType.audio) {
      request.files.add(await http.MultipartFile.fromPath(
          'mediaFile', file,
          contentType: MediaType('audio', 'mp3')));
    } else {
      request.files
          .add(await http.MultipartFile.fromPath('mediaFile', file));
    }

    http.StreamedResponse res;
    if (onProgress == null) {
      res = await request.send();
    } else {
      // same request, but we count the bytes as they leave the phone
      final int total = request.contentLength;
      final Stream<List<int>> body = request.finalize();
      final streamed = http.StreamedRequest('POST', request.url)
        ..headers.addAll(request.headers)
        ..contentLength = total;
      int sent = 0;
      body.listen((chunk) {
        sent += chunk.length;
        streamed.sink.add(chunk);
        onProgress(sent, total);
      }, onDone: () {
        streamed.sink.close();
      }, onError: (e) {
        streamed.sink.addError(e);
        streamed.sink.close();
      }, cancelOnError: true);
      res = await http.Client().send(streamed);
    }
    var responseData = await res.stream.toBytes();
    var responseString = String.fromCharCodes(responseData);
    dynamic data = _decoder.convert(responseString);
    if (showLoader) {
      Loader.dismiss();
    }

    return ApiResponse.fromJson(data);
  }

  // ---- Safe public API: a network error, timeout or non-JSON reply must never
  // leave the loader stuck (that froze the screen until the app was closed).
  Future<ApiResponse?> _safe(Future<ApiResponse?> Function() call,
      {Duration timeout = const Duration(seconds: 45)}) async {
    try {
      return await call().timeout(timeout);
    } catch (e) {
      // ignore: avoid_print
      print('API error: $e');
      Loader.dismiss();
      return null;
    }
  }

  Future<ApiResponse?> getApiWithoutToken({required String url}) =>
      _safe(() => _getApiWithoutTokenRaw(url: url));

  Future<ApiResponse?> getApi({required String url}) =>
      _safe(() => _getApiRaw(url: url));

  Future<ApiResponse?> postApi({required String url, required dynamic param}) =>
      _safe(() => _postApiRaw(url: url, param: param));

  Future<ApiResponse?> putApi({required String url, required dynamic param}) =>
      _safe(() => _putApiRaw(url: url, param: param));

  Future<ApiResponse?> deleteApi({required String url}) =>
      _safe(() => _deleteApiRaw(url: url));

  Future<ApiResponse?> postApiWithoutToken(
          {required String url, required dynamic param}) =>
      _safe(() => _postApiWithoutTokenRaw(url: url, param: param));

  Future<ApiResponse?> multipartImageUpload(
          {required String url, required Uint8List imageFileData}) =>
      _safe(() => _multipartImageUploadRaw(url: url, imageFileData: imageFileData),
          timeout: const Duration(minutes: 3));

  Future<ApiResponse?> uploadFile(
          {required String file,
          required UploadMediaType type,
          required GalleryMediaType mediaType,
          required String url,
          bool showLoader = true,
          void Function(int sent, int total)? onProgress}) =>
      _safe(
          () => _uploadFileRaw(
              file: file,
              type: type,
              mediaType: mediaType,
              url: url,
              showLoader: showLoader,
              onProgress: onProgress),
          timeout: const Duration(minutes: 10));
}
