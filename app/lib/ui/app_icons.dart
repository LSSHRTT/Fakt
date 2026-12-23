import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

/// Une seule famille d'icônes dans toute l'app : trait fin et arrondi
/// (Hugeicons « stroke rounded »). L'onglet actif garde la même icône,
/// juste un trait plus épais et la couleur verte.
typedef AppIconData = List<List<dynamic>>;

class AppIcons {
  AppIcons._();

  // Navigation
  static const home = HugeIcons.strokeRoundedHome01;
  static const bills = HugeIcons.strokeRoundedInvoice01;
  static const savings = HugeIcons.strokeRoundedMoneySavingJar;
  static const account = HugeIcons.strokeRoundedUserCircle;
  static const back = HugeIcons.strokeRoundedArrowLeft01;
  static const forward = HugeIcons.strokeRoundedArrowRight02;
  static const chevron = HugeIcons.strokeRoundedArrowRight01;
  static const outward = HugeIcons.strokeRoundedArrowUpRight01;
  static const share = HugeIcons.strokeRoundedShare08;
  static const bell = HugeIcons.strokeRoundedNotification03;
  static const close = HugeIcons.strokeRoundedCancel01;
  static const add = HugeIcons.strokeRoundedAdd01;

  // Actions
  static const scan = HugeIcons.strokeRoundedScanImage;
  static const camera = HugeIcons.strokeRoundedCamera01;
  static const gallery = HugeIcons.strokeRoundedImage01;
  static const refresh = HugeIcons.strokeRoundedRefresh;
  static const edit = HugeIcons.strokeRoundedEdit02;
  static const delete = HugeIcons.strokeRoundedDelete02;
  static const undo = HugeIcons.strokeRoundedUndo02;
  static const logout = HugeIcons.strokeRoundedLogout01;
  static const search = HugeIcons.strokeRoundedSearch01;
  static const rocket = HugeIcons.strokeRoundedRocket01;
  static const support = HugeIcons.strokeRoundedCustomerSupport;

  // États
  static const check = HugeIcons.strokeRoundedTick02;
  static const checkCircle = HugeIcons.strokeRoundedCheckmarkCircle02;
  static const offline = HugeIcons.strokeRoundedWifiDisconnected01;
  static const cloudOff = HugeIcons.strokeRoundedCloudOff;
  static const upload = HugeIcons.strokeRoundedCloudUpload;
  static const magic = HugeIcons.strokeRoundedSparkles;
  static const stats = HugeIcons.strokeRoundedAnalytics01;
  static const idea = HugeIcons.strokeRoundedBulb;
  static const clock = HugeIcons.strokeRoundedClock01;
  static const info = HugeIcons.strokeRoundedInformationCircle;
  static const help = HugeIcons.strokeRoundedHelpCircle;

  // Formulaires et infos
  static const mail = HugeIcons.strokeRoundedMail01;
  static const mailOpen = HugeIcons.strokeRoundedMailOpen;
  static const user = HugeIcons.strokeRoundedUser;
  static const location = HugeIcons.strokeRoundedLocation01;
  static const document = HugeIcons.strokeRoundedFile01;
  static const shield = HugeIcons.strokeRoundedShield01;
  static const receipt = HugeIcons.strokeRoundedInvoice03;
  static const calendar = HugeIcons.strokeRoundedCalendar03;
  static const tag = HugeIcons.strokeRoundedTag01;
  static const euro = HugeIcons.strokeRoundedEuro;
  static const sun = HugeIcons.strokeRoundedSun03;
  static const crop = HugeIcons.strokeRoundedCrop;

  // Contenu d'une offre
  static const data = HugeIcons.strokeRoundedDatabase01;
  static const signal = HugeIcons.strokeRoundedSignalFull02;
  static const tv = HugeIcons.strokeRoundedTv01;
  static const speed = HugeIcons.strokeRoundedDashboardSpeed01;
  static const people = HugeIcons.strokeRoundedUserGroup;

  // Catégories
  static const energy = HugeIcons.strokeRoundedFlash;
  static const gas = HugeIcons.strokeRoundedFire;
  static const mobile = HugeIcons.strokeRoundedSmartPhone01;
  static const internet = HugeIcons.strokeRoundedWifi01;
  static const car = HugeIcons.strokeRoundedCar01;
  static const house = HugeIcons.strokeRoundedHome09;
  static const health = HugeIcons.strokeRoundedShield02;
  static const bank = HugeIcons.strokeRoundedBank;
  static const water = HugeIcons.strokeRoundedDroplet;
}

/// Icône de l'app (remplace `Icon`).
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 22, this.color, this.strokeWidth = 1.7});

  final AppIconData icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return HugeIcon(icon: icon, size: size, color: color, strokeWidth: strokeWidth);
  }
}
