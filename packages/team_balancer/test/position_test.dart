import 'package:team_balancer/team_balancer.dart';
import 'package:test/test.dart';

void main() {
  test('parses position codes case-insensitively', () {
    expect(Position.fromCode('gk'), Position.gk);
    expect(Position.fromCode('FWD'), Position.fwd);
  });

  test('rejects unknown codes', () {
    expect(() => Position.fromCode('ST'), throwsArgumentError);
  });
}
