class UserModel {
  final int userID;
  final String userEmail;
  final String userName;
  final String userRole;
  final String? userContact;

  /// False until the first-time setup is done (name/phone; drivers also
  /// set their own password). See SetupProfileView.
  final bool isSetupComplete;
  final String accountStatus;
  final String? userMatricNo;

  UserModel({
    required this.userID,
    required this.userEmail,
    required this.userName,
    required this.userRole,
    this.userContact,
    this.isSetupComplete = true,
    this.accountStatus = 'Active',
    this.userMatricNo,
  });

  /// False when the admin has deactivated the account.
  bool get isActive => accountStatus.toLowerCase() != 'inactive';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final setup = json['IsSetupComplete'];

    return UserModel(
      userID: json['UserID'] is int
          ? json['UserID'] as int
          : int.tryParse(json['UserID']?.toString() ?? '') ?? 0,
      userEmail: json['UserEmail']?.toString() ?? '',
      userName: json['UserName']?.toString() ?? '',
      userRole: json['UserRole']?.toString() ?? '',
      userContact: json['UserContact']?.toString(),
      // A user saved on the phone before this update has no IsSetupComplete:
      // treat it as done; the server's value replaces it at the next start.
      isSetupComplete: setup == null ||
          setup == true ||
          setup == 1 ||
          setup.toString() == '1',
      // Users saved on the phone before this update have no AccountStatus.
      accountStatus: json['AccountStatus']?.toString() ?? 'Active',
      userMatricNo: json['UserMatricNo']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'UserID': userID,
      'UserEmail': userEmail,
      'UserName': userName,
      'UserRole': userRole,
      'UserContact': userContact,
      'IsSetupComplete': isSetupComplete,
      'AccountStatus': accountStatus,
      'UserMatricNo': userMatricNo,
    };
  }
}
