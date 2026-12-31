import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum LinkCategory {
  shop('Shops & Drogerien', Icons.shopping_bag_outlined, AppTheme.jewelCrimson),
  indie('Indie- & Spezial-Marken', Icons.auto_awesome_outlined, AppTheme.jewelPurple),
  knowledge('Pflege & Wissen', Icons.menu_book_outlined, AppTheme.jewelEmerald),
  inspiration('Swatches & Inspiration', Icons.palette_outlined, AppTheme.jewelGold);

  const LinkCategory(this.label, this.icon, this.accentColor);

  final String label;
  final IconData icon;
  final Color accentColor;

  static LinkCategory fromKey(String? key) {
    return LinkCategory.values.firstWhere(
      (e) => e.name == key,
      orElse: () => LinkCategory.shop,
    );
  }
}

class SavedLink {
  const SavedLink({
    this.id,
    required this.title,
    required this.url,
    this.category = LinkCategory.shop,
    this.description = '',
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String url;
  final LinkCategory category;
  final String description;
  final DateTime createdAt;

  SavedLink copyWith({
    int? id,
    String? title,
    String? url,
    LinkCategory? category,
    String? description,
    DateTime? createdAt,
  }) {
    return SavedLink(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      category: category ?? this.category,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title.trim(),
      'url': url.trim(),
      'category': category.name,
      'description': description.trim(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SavedLink.fromMap(Map<String, Object?> map) {
    return SavedLink(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? '',
      url: (map['url'] as String?) ?? '',
      category: LinkCategory.fromKey(map['category'] as String?),
      description: (map['description'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  static List<SavedLink> defaultStarterLinks() {
    final now = DateTime.now();
    return [
      SavedLink(
        title: 'dm – Nagellack',
        url: 'https://www.dm.de/make-up/naegel/nagellack',
        category: LinkCategory.shop,
        description: 'Drogerie-Klassiker wie essie, Catrice, essence & trend !t up.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Rossmann – Nagellack',
        url: 'https://www.rossmann.de/de/make-up/naegel/nagellack/c/olcat3_2906',
        category: LinkCategory.shop,
        description: 'Große Auswahl inkl. Rival loves me, Manhattan & essie.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Douglas – Nagellack',
        url: 'https://www.douglas.de/de/c/make-up/naegel/nagellack/010501',
        category: LinkCategory.shop,
        description: 'OPI, Dior, Chanel, essie & hochwertige Pflege-Lacke.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Hypnotic Polish (EU Indie-Shop)',
        url: 'https://www.hypnoticpolish.com',
        category: LinkCategory.shop,
        description: 'EU-Händler für internationale Indie-Marken (ILNP, Cirque, KBShimmer) ohne Zoll.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Nailland (EU Indie-Shop)',
        url: 'https://nailland.hu',
        category: LinkCategory.shop,
        description: 'Riesige europäische Auswahl an Holo-, Multi-Chrome- & Magnetic-Lacken.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Holo Taco',
        url: 'https://www.holotaco.com/',
        category: LinkCategory.indie,
        description: 'Bekannt für intensive lineare Holos, Glitzer & Effekt-Topper (inkl. direktem URL-Import!).',
        createdAt: now,
      ),
      SavedLink(
        title: 'ILNP – I Love Nail Polish',
        url: 'https://www.ilnp.com',
        category: LinkCategory.indie,
        description: 'Legendäre Multi-Chrome-, Holo- & Cat-Eye-Finishes.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Mooncat',
        url: 'https://www.mooncat.com',
        category: LinkCategory.indie,
        description: 'Dramatische dunkle Farben, Schimmer & magnetische Effekte.',
        createdAt: now,
      ),
      SavedLink(
        title: 'The Salon Life (Naturnagel-Pflege)',
        url: 'https://www.youtube.com/@TheSalonLife',
        category: LinkCategory.knowledge,
        description: 'Fundierte Tipps zu gesunden Naturnägeln, Nagelhautpflege & Haltbarkeit.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Kelli Marissa – Reviews & Tutorials',
        url: 'https://www.youtube.com/@KelliMarissa',
        category: LinkCategory.knowledge,
        description: 'Ehrliche Swatch-Reviews, Lackier-Techniken & Farbvergleiche.',
        createdAt: now,
      ),
      SavedLink(
        title: 'Lacquergram – Swatch-Datenbank',
        url: 'https://lacquergram.com',
        category: LinkCategory.inspiration,
        description: 'Echte Community-Swatches anschauen, bevor man einen Lack kauft.',
        createdAt: now,
      ),
      SavedLink(
        title: 'RedditLaqueristas (Community & Dupes)',
        url: 'https://www.reddit.com/r/RedditLaqueristas/',
        category: LinkCategory.inspiration,
        description: 'Inspiration, Farbkombis, Dupe-Suche & Wissenssammlung.',
        createdAt: now,
      ),
    ];
  }
}
