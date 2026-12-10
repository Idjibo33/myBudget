import 'dart:js_interop';

@JS('document.baseURI')
external String get _baseUri;

@JS('location.replace')
external void _remplacerPage(String url);

Uri get baseApplicationWeb => Uri.parse(_baseUri);

void actualiserApplicationWeb() {
  final page = Uri.base;
  final actualisee = page.replace(
    queryParameters: {
      ...page.queryParametersAll,
      'maj': DateTime.now().microsecondsSinceEpoch.toString(),
    },
  );
  _remplacerPage(actualisee.toString());
}
