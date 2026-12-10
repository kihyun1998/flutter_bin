enum BinaryFileMetadataJsonKey {
  version,
  productName,
  fileDescription,
  legalCopyright,
  originalFilename,
  companyName,
  ;

  String get key {
    return toString().split('.').last;
  }
}

/// Represents file metadata information.
///
/// Each field is the value the source states, `''` when the source states it as
/// the empty string, or null when the source carries no such value (ADR-0006).
class BinaryFileMetadata {
  final String? version;
  final String? productName;
  final String? fileDescription;
  final String? legalCopyright;
  final String? originalFilename;
  final String? companyName;

  /// Reads each field from its [BinaryFileMetadataJsonKey] key; a missing key
  /// is null.
  factory BinaryFileMetadata.fromJson(Map<String, dynamic> json) {
    return BinaryFileMetadata(
      version: json[BinaryFileMetadataJsonKey.version.key] as String?,
      productName: json[BinaryFileMetadataJsonKey.productName.key] as String?,
      fileDescription:
          json[BinaryFileMetadataJsonKey.fileDescription.key] as String?,
      legalCopyright:
          json[BinaryFileMetadataJsonKey.legalCopyright.key] as String?,
      originalFilename:
          json[BinaryFileMetadataJsonKey.originalFilename.key] as String?,
      companyName: json[BinaryFileMetadataJsonKey.companyName.key] as String?,
    );
  }

  BinaryFileMetadata({
    this.version,
    this.productName,
    this.fileDescription,
    this.legalCopyright,
    this.originalFilename,
    this.companyName,
  });
}
