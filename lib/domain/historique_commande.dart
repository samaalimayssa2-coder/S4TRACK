class HistoriqueCommande {
  final String vbeln;
  final String dateCr;
  final String heureCr;
  final String userCr;
  final String datePatronage;
  final String heurePatronage;
  final String dateSign;
  final String dateOfCoup;
  final List<HistoriqueCoupe> coup;
  final List<HistoriqueBl> blCoup;
  final List<HistoriqueBl> recpConf;
  final List<HistoriqueBl> blConf;
  final List<HistoriqueBl> blAnimation;
  final List<HistoriqueBl> blLava;
  final List<HistoriqueBl> recpLava;
  final List<HistoriqueBl> blRetour;
  final List<HistoriqueColisage> listeColisage;

  int get totalQteCoupee => coup.fold(0, (sum, item) => sum + item.qteC);
  int get totalQteConf => recpConf.fold(0, (sum, item) => sum + item.qte);
  int get totalQteLavage => recpLava.fold(0, (sum, item) => sum + item.qte);
  int get totalQteEmballee => listeColisage.fold(0, (sum, item) => sum + item.qteEmb);

  HistoriqueCommande({
    this.vbeln = '',
    this.dateCr = '',
    this.heureCr = '',
    this.userCr = '',
    this.datePatronage = '',
    this.heurePatronage = '',
    this.dateSign = '',
    this.dateOfCoup = '',
    this.coup = const [],
    this.blCoup = const [],
    this.recpConf = const [],
    this.blConf = const [],
    this.blAnimation = const [],
    this.blLava = const [],
    this.recpLava = const [],
    this.blRetour = const [],
    this.listeColisage = const [],
  });

  factory HistoriqueCommande.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
      if (json[key] != null && json[key] is List) {
        return (json[key] as List).map((e) => fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    }

    return HistoriqueCommande(
      vbeln: json['VBELN']?.toString() ?? '',
      dateCr: json['DATE_CR']?.toString() ?? '',
      heureCr: json['HEURE_CR']?.toString() ?? '',
      userCr: json['USER_CR']?.toString() ?? '',
      datePatronage: json['DATE_PATRO']?.toString() ?? '',
      heurePatronage: json['HEURE_PATRO']?.toString() ?? '',
      dateSign: json['DATE_SIGN']?.toString() ?? '',
      dateOfCoup: json['DATE_OF_COUP']?.toString() ?? '',
      coup: parseList('COUP', HistoriqueCoupe.fromJson),
      blCoup: parseList('BL_COUP', HistoriqueBl.fromJson),
      recpConf: parseList('RECP_CONF', HistoriqueBl.fromJson),
      blConf: parseList('BL_CONF', HistoriqueBl.fromJson),
      blAnimation: parseList('BL_ANIMATION', HistoriqueBl.fromJson),
      blLava: parseList('BL_LAVA', HistoriqueBl.fromJson),
      recpLava: parseList('RECP_LAVA', HistoriqueBl.fromJson),
      blRetour: parseList('BL_RETOUR', HistoriqueBl.fromJson),
      listeColisage: parseList('LISTE_COLISAGE', HistoriqueColisage.fromJson),
    );
  }

  static bool isValidDate(String? date) {
    if (date == null || date.trim().isEmpty) return false;
    if (date.startsWith('0000')) return false;
    return true;
  }
}

class HistoriqueCoupe {
  final String dateC;
  final String heureC;
  final int qteC;

  HistoriqueCoupe({
    this.dateC = '',
    this.heureC = '',
    this.qteC = 0,
  });

  factory HistoriqueCoupe.fromJson(Map<String, dynamic> json) {
    return HistoriqueCoupe(
      dateC: json['DATE_C']?.toString() ?? '',
      heureC: json['HEURE_C']?.toString() ?? '',
      qteC: (json['QTE_C'] as num?)?.toInt() ?? 0,
    );
  }
}

class HistoriqueBl {
  final String bl;
  final String dateBl;
  final String heureBl;
  final String chauffeur;
  final int qte;
  final String destination;

  HistoriqueBl({
    this.bl = '',
    this.dateBl = '',
    this.heureBl = '',
    this.chauffeur = '',
    this.qte = 0,
    this.destination = '',
  });

  factory HistoriqueBl.fromJson(Map<String, dynamic> json) {
    return HistoriqueBl(
      bl: json['BL']?.toString() ?? '',
      dateBl: json['DATE_BL']?.toString() ?? '',
      heureBl: json['HEURE_BL']?.toString() ?? '',
      chauffeur: json['CHAUFFEUR']?.toString() ?? '',
      qte: (json['QTE_C'] as num?)?.toInt() ?? 0,
      destination: json['DESTINATION']?.toString() ?? '',
    );
  }
}

class HistoriqueColisage {
  final String dateEx;
  final int qteEmb;
  final String nCol;
  final String nFact;

  HistoriqueColisage({
    this.dateEx = '',
    this.qteEmb = 0,
    this.nCol = '',
    this.nFact = '',
  });

  factory HistoriqueColisage.fromJson(Map<String, dynamic> json) {
    return HistoriqueColisage(
      dateEx: json['DATEEX']?.toString() ?? '',
      qteEmb: (json['QTE_EMB'] as num?)?.toInt() ?? 0,
      nCol: json['NCOL']?.toString() ?? '',
      nFact: json['N_FACT']?.toString() ?? '',
    );
  }
}
