/// Strongly-typed entity status enum, preventing raw-string typos.
enum EntityStatus {
  active,
  archived,
  draft,
  pending;

  /// Human-readable label matching the SQLite stored value.
  String get label {
    switch (this) {
      case EntityStatus.active:
        return 'Active';
      case EntityStatus.archived:
        return 'Archived';
      case EntityStatus.draft:
        return 'Draft';
      case EntityStatus.pending:
        return 'Pending';
    }
  }

  /// Parses a raw string from SQLite or JSON into [EntityStatus].
  /// Defaults to [EntityStatus.active] for unrecognized values.
  static EntityStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'active':
        return EntityStatus.active;
      case 'archived':
        return EntityStatus.archived;
      case 'draft':
        return EntityStatus.draft;
      case 'pending':
        return EntityStatus.pending;
      default:
        return EntityStatus.active;
    }
  }
}
