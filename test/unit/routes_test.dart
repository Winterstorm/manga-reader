import 'package:flutter_test/flutter_test.dart';
import 'package:manga_reader/ui/shell/routes.dart';

void main() {
  test('a title route is built from identifiers, never from an object', () {
    // A route that carried a Title could not survive a cold start from a
    // deep link, because there would be no Title to carry.
    expect(
      Routes.titlePath(sourceId: 'org.example', titleId: 'abc-123'),
      '/title/org.example/abc-123',
    );
  });

  test('the route patterns name their parameters', () {
    expect(Routes.title, contains(':sourceId'));
    expect(Routes.title, contains(':titleId'));
  });
}
