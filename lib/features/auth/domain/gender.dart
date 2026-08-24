/// Which half of the map an account is listed under.
///
/// It answers one question — whose Giftboxes should this person be shown — and
/// nothing else in the app reads it. There is no profile field for it and no
/// setting: it is asked once, at registration, and never again.
///
/// That is not a shortcut. Discover deals people the half of the map they are
/// not in, so an answer that could be edited would be worth editing, and a
/// filter people can flip is a filter that means nothing by the end of the
/// week. Somebody who answers wrongly goes through support, where a person
/// sees it happen once; somebody who answers wrongly on purpose is a report.
enum Gender {
  female('FEMALE'),
  male('MALE');

  const Gender(this.wireValue);

  final String wireValue;

  static Gender? fromWire(String? value) {
    for (final gender in Gender.values) {
      if (gender.wireValue == value) return gender;
    }
    return null;
  }

  /// The half of the map somebody with this answer can narrow to.
  ///
  /// Always the other one. There is deliberately no "only people like me":
  /// a map that can be narrowed to one's own side is a map that can be used
  /// to avoid somebody, and the filter exists to find people rather than to
  /// route around them.
  Gender get opposite => this == female ? male : female;
}
