# db/seeds.rb
# Helper to convert a realm name to a symbol key
def realm_key(name)
  name.downcase
  .gsub(/[éè]/, 'e')
  .gsub(/[ü]/, 'u')
  .gsub(/[ö]/, 'o')
  .gsub(/[æ]/, 'ae')
  .gsub(/[ø]/, 'o')
  .gsub(/&/, 'and')
  .gsub(/[^a-z0-9\s]/, '')
  .strip
  .gsub(/\s+/, '_')
  .to_sym
end

# Religions
religions = {
  catholic: Religion.create!(name: 'Catholic', group: 'Christian', color: '#FFD700'),
  counter_reformed: Religion.create!(name: 'Counter-Reformed Catholic', group: 'Christian', color: '#DAA520'),
  protestant: Religion.create!(name: 'Protestant', group: 'Christian', color: '#4169E1'),
  orthodox: Religion.create!(name: 'Orthodox', group: 'Christian', color: '#8B008B'),
  muslim: Religion.create!(name: 'Muslim', group: 'Islamic', color: '#228B22'),
  diverse: Religion.create!(name: 'Diverse Faiths', group: 'Other', color: '#808080'),
  revolutionary: Religion.create!(name: 'Revolutionary Ideology', group: 'Secular', color: '#DC143C')
}

# Trade Nodes
trade_nodes = {
  english_channel: TradeNode.create!(name: 'English Channel'),
  lubeck: TradeNode.create!(name: 'Lübeck'),
  genoa: TradeNode.create!(name: 'Genoa'),
  venice: TradeNode.create!(name: 'Venice'),
  sevilla: TradeNode.create!(name: 'Sevilla'),
  bordeaux: TradeNode.create!(name: 'Bordeaux'),
  champagne: TradeNode.create!(name: 'Champagne'),
  wien: TradeNode.create!(name: 'Wien'),
  tunis: TradeNode.create!(name: 'Tunis'),
  alexandria: TradeNode.create!(name: 'Alexandria'),
  beijing: TradeNode.create!(name: 'Beijing'),
  malacca: TradeNode.create!(name: 'Malacca'),
  zanzibar: TradeNode.create!(name: 'Zanzibar'),
  ivory_coast: TradeNode.create!(name: 'Ivory Coast'),
  caribbean: TradeNode.create!(name: 'Caribbean')
}

# Areas
areas = {
  scotland: Area.create!(name: 'Scotland'),
  far_east: Area.create!(name: 'Far East'),
  africa: Area.create!(name: 'Africa'),
  ostlandet: Area.create!(name: 'Østlandet'),
  brandenburg: Area.create!(name: 'Brandenburg'),
  americas: Area.create!(name: 'Americas'),
  netherlands: Area.create!(name: 'Netherlands'),
  central_italy: Area.create!(name: 'Central Italy'),
  aquitaine: Area.create!(name: 'Aquitaine'),
  seine: Area.create!(name: 'Seine'),
  bavaria_swabia: Area.create!(name: 'Bavaria & Swabia'),
  languedoc: Area.create!(name: 'Languedoc'),
  india_arabia: Area.create!(name: 'India & Arabia'),
  flanders_wallonia: Area.create!(name: 'Flanders & Wallonia'),
  vestlandet: Area.create!(name: 'Vestlandet'),
  svealand: Area.create!(name: 'Svealand'),
  croatia_bosnia: Area.create!(name: 'Croatia & Bosnia'),
  loire: Area.create!(name: 'Loire'),
  burgundy: Area.create!(name: 'Burgundy'),
  lower_saxony: Area.create!(name: 'Lower Saxony'),
  lombardy: Area.create!(name: 'Lombardy'),
  bohemia: Area.create!(name: 'Bohemia'),
  castile: Area.create!(name: 'Castile'),
  aragon: Area.create!(name: 'Aragon'),
  naples: Area.create!(name: 'Naples'),
  tunisia: Area.create!(name: 'Tunisia'),
  east_anglia: Area.create!(name: 'East Anglia'),
  switzerland: Area.create!(name: 'Switzerland'),
  northern_morocco: Area.create!(name: 'Northern Morocco'),
  leon: Area.create!(name: 'Leon'),
  saxony: Area.create!(name: 'Saxony'),
  andalucia: Area.create!(name: 'Andalucia'),
  gotaland_skane: Area.create!(name: 'Gotaland & Skane'),
  norrland: Area.create!(name: 'Norrland'),
  prussia: Area.create!(name: 'Prussia'),
  jutland: Area.create!(name: 'Jutland'),
  westphalia: Area.create!(name: 'Westphalia'),
  ireland: Area.create!(name: 'Ireland'),
  northumbria: Area.create!(name: 'Northumbria'),
  rhineland: Area.create!(name: 'Rhineland'),
  sjaelland_fyn: Area.create!(name: 'Sjælland & Fyn'),
  venetia: Area.create!(name: 'Venetia'),
  tirol: Area.create!(name: 'Tirol'),
  pomerania: Area.create!(name: 'Pomerania'),
  macronesia: Area.create!(name: 'Macronesia'),
  brittany_normandy: Area.create!(name: 'Britanny & Normandy'),
  corsica_sardinia: Area.create!(name: 'Corsica & Sardinia'),
  algiers: Area.create!(name: 'Algiers'),
  wielkopolska: Area.create!(name: 'Wielkopolska'),
  hungarian_plain: Area.create!(name: 'Hungarian Plain'),
  portugal: Area.create!(name: 'Portugal'),
  north_sahara: Area.create!(name: 'North Sahara'),
  dalmatia: Area.create!(name: 'Dalmatia'),
  royal_hungary: Area.create!(name: 'Royal Hungary'),
  tripolitania: Area.create!(name: 'Tripolitania'),
  trondelag: Area.create!(name: 'Trøndelag'),
  austria: Area.create!(name: 'Austria'),
  wales_wessex: Area.create!(name: 'Wales & Wessex'),
  sicily: Area.create!(name: 'Sicily'),
  southern_morocco: Area.create!(name: 'Southern Morocco'),
  asia: Area.create!(name: "Northern/Central Asia"),

  # --- New areas from the capital list ---
  macedonia_thrace: Area.create!(name: 'Macedonia & Thrace'),
  mazovia_malopolska: Area.create!(name: 'Mazovia & Malopolska'),
  crimea: Area.create!(name: 'Crimea'),
  estonia_livonia: Area.create!(name: 'Estonia & Livonia'),
  vologda: Area.create!(name: 'Vologda'),
  kurdistan: Area.create!(name: 'Kurdistan'),
  moscow_ryazan: Area.create!(name: 'Moscow & Ryazan'),
  central_russia: Area.create!(name: 'Central Russia'),
  rum: Area.create!(name: 'Rum'),
  lithuania: Area.create!(name: 'Lithuania'),
  karaman: Area.create!(name: 'Karaman'),
  kazan: Area.create!(name: 'Kazan'),
  novgorod: Area.create!(name: 'Novgorod'),
  cyprus: Area.create!(name: 'Cyprus'),
  caucasus: Area.create!(name: 'Caucasus'),
  perm: Area.create!(name: 'Perm'),
  greece: Area.create!(name: 'Greece'),
  transcaucasia: Area.create!(name: 'Transcaucasia'),
  circassia: Area.create!(name: 'Circassia'),
  serbia_albania: Area.create!(name: 'Serbia & Albania'),
  moldavia: Area.create!(name: 'Moldavia'),
  northern_anatolia: Area.create!(name: 'Northern Anatolia'),
  wallachia: Area.create!(name: 'Wallachia'),
  saratov: Area.create!(name: 'Saratov'),
  egypt: Area.create!(name: 'Egypt'),
  astrakhan: Area.create!(name: 'Astrakhan'),
  transylvania: Area.create!(name: 'Transylvania'),
  kazakhstan: Area.create!(name: 'Kazakhstan'),
  yarkand: Area.create!(name: 'Yarkand'),
  mongolia: Area.create!(name: 'Mongolia'),
  nogai: Area.create!(name: 'Nogai'),
  oirat: Area.create!(name: 'Oirat'),
  chagatai: Area.create!(name: 'Chagatai'),
  manchu: Area.create!(name: 'Manchu'),
  tuymen: Area.create!(name: 'Tuymen'),
}

# Realms
# Import Realms from CSV
csv_path = Rails.root.join("data", "realms.csv")
csv_data = CSV.read(csv_path, headers: true)

realms = {}

csv_data.each do |row|
  map = row["Map"]&.strip
  realm_name = row["Realm"]&.strip
  capital_ref = row["Capital Area"]&.strip
  is_distant = map&.start_with?("Distant Continents")

  next if realm_name.blank?

  # Skip if we've already created this realm (handles duplicates in CSV)
  realm_key = realm_key(realm_name)
  next if realms.key?(realm_key)

  if is_distant
    area_name = map.sub(/\ADistant Continents\s*-\s*/, "").strip
    area = Area.find_by(name: area_name)
    if area.nil?
      Rails.logger.warn("Realm '#{realm_name}': could not find area for province '#{capital_ref}'")
    end

    puts "#{area_name} -> #{area}"

    Province.find_or_create_by!(name: capital_ref) do |province|
      province.area = area
    end

    realms[realm_key] = Realm.create!(
      name: realm_name,
      capital_area: area
    )
  else
    # Standard realm — Capital Area is an area
    capital_area = Area.find_by(name: capital_ref)

    if capital_area.nil? && capital_ref.present?
      Rails.logger.warn("Realm '#{realm_name}': capital area '#{capital_ref}' not found — creating without capital")
    end

    realms[realm_key] = Realm.create!(
      name: realm_name,
      capital_area: capital_area
    )
  end
end


# Provinces
# :realm_1444 is the owner in 1444 (realm_1618 left nil for now — to be populated later)
provinces_data = [
  { name: 'Aberdeen', area: :scotland, realm_1444: :scotland, realm_1618: :scotland, has_port: true },
  { name: 'Akershus', area: :ostlandet, realm_1444: :norway, size: :large },
  { name: 'Altmark', area: :brandenburg, realm_1444: :brandenburg },
  { name: 'Amsterdam', area: :netherlands, realm_1444: :holland },
  { name: 'Ancona', area: :central_italy, realm_1444: :papal_states },
  { name: 'Anjou', area: :aquitaine, realm_1444: :provence },
  { name: 'Antwerpen', area: :flanders_wallonia, realm_1444: :brabant, size: :large },
  { name: 'Armagnac', area: :aquitaine, realm_1444: :france },
  { name: 'Artois', area: :seine, realm_1444: :burgundy },
  { name: 'Augsburg', area: :bavaria_swabia, realm_1444: :augsburg },
  { name: 'Avignon', area: :languedoc, realm_1444: :papal_states },
  { name: 'Ayrshire', area: :scotland, realm_1444: :scotland },
  { name: 'Badajoz', area: :leon, realm_1444: :castile },
  { name: 'Baleares', area: :aragon, realm_1444: :aragon },
  { name: 'Barcelona', area: :aragon, realm_1444: :aragon },
  { name: 'Bari', area: :naples, realm_1444: :naples },
  { name: 'Begenhus', area: :vestlandet, realm_1444: :norway },
  { name: 'Bergslagen', area: :svealand, realm_1444: :sweden },
  { name: 'Berlin', area: :brandenburg, realm_1444: :brandenburg, size: :large },
  { name: 'Bern', area: :switzerland, realm_1444: :switzerland, size: :large },
  { name: 'Berry', area: :loire, realm_1444: :france },
  { name: 'Bizerte', area: :tunisia, realm_1444: :tunis },
  { name: 'Bordeaux', area: :aquitaine, realm_1444: :england },
  { name: 'Borgarsylsa', area: :ostlandet, realm_1444: :norway },
  { name: 'Bosnia', area: :croatia_bosnia, realm_1444: :bosnia, size: :large },
  { name: 'Bourbon', area: :loire, realm_1444: :france },
  { name: 'Bourgogne', area: :burgundy, realm_1444: :burgundy, size: :large },
  { name: 'Braunsweig', area: :lower_saxony, realm_1444: :brunswick, size: :large },
  { name: 'Breda', area: :netherlands, realm_1444: :brabant },
  { name: 'Bremen', area: :lower_saxony, realm_1444: :bremen },
  { name: 'Brescia', area: :lombardy, realm_1444: :venice },
  { name: 'Brugge', area: :flanders_wallonia, realm_1444: :flanders, size: :large },
  { name: 'Budejovice', area: :bohemia, realm_1444: :bohemia },
  { name: 'Burgos', area: :castile, realm_1444: :castile },
  { name: 'Canarias', area: :macronesia, realm_1444: :castile },
  { name: 'Caux', area: :brittany_normandy, realm_1444: :england },
  { name: 'Champagne', area: :seine, realm_1444: :france },
  { name: 'Corsica', area: :corsica_sardinia, realm_1444: :genoa },
  { name: 'Cremona', area: :lombardy, realm_1444: :milan },
  { name: 'Cueta', area: :northern_morocco, realm_1444: :portugal },
  { name: 'Córdoba', area: :andalucia, realm_1444: :castile },
  { name: 'Danzig', area: :prussia, realm_1444: :teutonic_order, size: :large },
  { name: 'Dresden', area: :saxony, realm_1444: :saxony, size: :large },
  { name: 'Essex', area: :east_anglia, realm_1444: :england },
  { name: 'Ferrara', area: :central_italy, realm_1444: :ferrara },
  { name: 'Fez', area: :northern_morocco, realm_1444: :morocco, size: :large },
  { name: 'Firenze', area: :central_italy, realm_1444: :firenze, size: :large },
  { name: 'Franche-Comté', area: :burgundy, realm_1444: :burgundy },
  { name: 'Frankfurt', area: :westphalia, realm_1444: :frankfurt },
  { name: 'Friesland', area: :netherlands, realm_1444: :friesland },
  { name: 'Galicia', area: :leon, realm_1444: :castile },
  { name: 'Gelre', area: :netherlands, realm_1444: :gelre },
  { name: 'Genève', area: :switzerland, realm_1444: :savoy },
  { name: 'Genova', area: :lombardy, realm_1444: :genoa, size: :large },
  { name: 'Gharb', area: :northern_morocco, realm_1444: :morocco },
  { name: 'Ghent', area: :flanders_wallonia, realm_1444: :flanders },
  { name: 'Gibraltar', area: :andalucia, realm_1444: :granada },
  { name: 'Gotland', area: :gotaland_skane, realm_1444: :denmark },
  { name: 'Granada', area: :andalucia, realm_1444: :granada, size: :large },
  { name: 'Hälsingland', area: :norrland, realm_1444: :sweden },
  { name: 'Hamburg', area: :lower_saxony, realm_1444: :hamburg },
  { name: 'Hanover', area: :lower_saxony, realm_1444: :brunswick },
  { name: 'Holstein', area: :jutland, realm_1444: :holstein, size: :large },
  { name: 'Hum', area: :croatia_bosnia, realm_1444: :bosnia },
  { name: 'Kabylia', area: :algiers, realm_1444: :tunis },
  { name: 'Kalisz', area: :wielkopolska, realm_1444: :bohemia },
  { name: 'Kärnten', area: :tirol, realm_1444: :austria },
  { name: 'Kleve', area: :westphalia, realm_1444: :cleves },
  { name: 'København', area: :sjaelland_fyn, realm_1444: :denmark, size: :large },
  { name: 'Krain', area: :venetia, realm_1444: :austria },
  { name: 'Kulm', area: :prussia, realm_1444: :teutonic_order },
  { name: 'Laighin', area: :ireland, realm_1444: :laighin },
  { name: 'Lancashire', area: :northumbria, realm_1444: :england },
  { name: 'Landschut', area: :bavaria_swabia, realm_1444: :bavaria },
  { name: 'Leipzig', area: :saxony, realm_1444: :saxony },
  { name: 'Liège', area: :flanders_wallonia, realm_1444: :liege },
  { name: 'Lienz', area: :tirol, realm_1444: :austria },
  { name: 'Limousin', area: :loire, realm_1444: :france },
  { name: 'Lisboa', area: :portugal, realm_1444: :portugal, size: :large },
  { name: 'London', area: :east_anglia, realm_1444: :england, size: :large },
  { name: 'Lorraine', area: :rhineland, realm_1444: :lorraine, size: :large },
  { name: 'Lothian', area: :scotland, realm_1444: :scotland, size: :large },
  { name: 'Lübeck', area: :pomerania, realm_1444: :lubeck },
  { name: 'Lund', area: :gotaland_skane, realm_1444: :denmark },
  { name: 'Luxembourg', area: :flanders_wallonia, realm_1444: :burgundy },
  { name: 'Lyon', area: :burgundy, realm_1444: :france },
  { name: 'Madeira', area: :macronesia, realm_1444: :portugal },
  { name: 'Madrid', area: :castile, realm_1444: :castile, size: :large },
  { name: 'Magdeburg', area: :lower_saxony, realm_1444: :magdeburg },
  { name: 'Maine', area: :brittany_normandy, realm_1444: :england },
  { name: 'Mainz', area: :rhineland, realm_1444: :mainz },
  { name: 'Malta', area: :sicily, realm_1444: :aragon },
  { name: 'Mantova', area: :lombardy, realm_1444: :mantua },
  { name: 'Marrakech', area: :northern_morocco, realm_1444: :morocco },
  { name: 'Mecklenberg', area: :pomerania, realm_1444: :mecklenberg },
  { name: 'Mesina', area: :sicily, realm_1444: :aragon },
  { name: 'Mhumhain', area: :ireland, realm_1444: :mhumhain },
  { name: 'Milano', area: :lombardy, realm_1444: :milan, size: :large },
  { name: 'Mitidja', area: :algiers, realm_1444: :tunis },
  { name: 'Montpellier', area: :languedoc, realm_1444: :france },
  { name: 'München', area: :bavaria_swabia, realm_1444: :bavaria, size: :large },
  { name: 'Münster', area: :westphalia, realm_1444: :munster },
  { name: 'Murcia', area: :castile, realm_1444: :castile },
  { name: 'Namur', area: :flanders_wallonia, realm_1444: :burgundy },
  { name: 'Nantes', area: :brittany_normandy, realm_1444: :brittany, size: :large },
  { name: 'Napoli', area: :naples, realm_1444: :naples, size: :large },
  { name: 'Navarra', area: :aragon, realm_1444: :navarra },
  { name: 'Normandie', area: :brittany_normandy, realm_1444: :england },
  { name: 'Northumberland', area: :northumbria, realm_1444: :england },
  { name: 'Nürnberg', area: :saxony, realm_1444: :nurnberg },
  { name: 'Olomouc', area: :bohemia, realm_1444: :bohemia },
  { name: 'Oran', area: :algiers, realm_1444: :tlemcen },
  { name: 'Östergötland', area: :gotaland_skane, realm_1444: :sweden },
  { name: 'Österreich', area: :austria, realm_1444: :austria },
  { name: 'Østjylland', area: :jutland, realm_1444: :denmark },
  { name: 'Oxford', area: :east_anglia, realm_1444: :england },
  { name: 'Pale', area: :ireland, realm_1444: :england },
  { name: 'Palermo', area: :sicily, realm_1444: :aragon },
  { name: 'Paris', area: :seine, realm_1444: :france, size: :large },
  { name: 'Parma', area: :lombardy, realm_1444: :milan },
  { name: 'Perth', area: :scotland, realm_1444: :scotland },
  { name: 'Pest', area: :hungarian_plain, realm_1444: :hungary, size: :large },
  { name: 'Pfalz', area: :rhineland, realm_1444: :the_palatinate },
  { name: 'Picardie', area: :seine, realm_1444: :burgundy },
  { name: 'Piemonte', area: :lombardy, realm_1444: :savoy },
  { name: 'Pisa', area: :central_italy, realm_1444: :firenze },
  { name: 'Poitou', area: :aquitaine, realm_1444: :france },
  { name: 'Porto', area: :portugal, realm_1444: :portugal },
  { name: 'Potsdam', area: :brandenburg, realm_1444: :brandenburg },
  { name: 'Poznań', area: :wielkopolska, realm_1444: :bohemia },
  { name: 'Pozsony', area: :royal_hungary, realm_1444: :hungary },
  { name: 'Praha', area: :bohemia, realm_1444: :bohemia, size: :large },
  { name: 'Provence', area: :languedoc, realm_1444: :provence, size: :large },
  { name: 'Qafsah', area: :north_sahara, realm_1444: :djerid },
  { name: 'Ragusa', area: :dalmatia, realm_1444: :ragusa },
  { name: 'Regensberg', area: :bavaria_swabia, realm_1444: :bavaria },
  { name: 'Rennes', area: :brittany_normandy, realm_1444: :brittany },
  { name: 'Rijeka', area: :dalmatia, realm_1444: :croatia },
  { name: 'Roma', area: :central_italy, realm_1444: :papal_states, size: :large },
  { name: 'Rudohori', area: :bohemia, realm_1444: :bohemia },
  { name: 'Saintonge', area: :aquitaine, realm_1444: :france },
  { name: 'Salamanca', area: :leon, realm_1444: :castile },
  { name: 'Salerno', area: :naples, realm_1444: :naples },
  { name: 'Salzburg', area: :bavaria_swabia, realm_1444: :salzburg },
  { name: 'Sardenya', area: :corsica_sardinia, realm_1444: :aragon },
  { name: 'Savoie', area: :burgundy, realm_1444: :savoy, size: :large },
  { name: 'Sevilla', area: :andalucia, realm_1444: :castile },
  { name: 'Shrewsbury', area: :wales_wessex, realm_1444: :england },
  { name: 'Siena', area: :central_italy, realm_1444: :siena },
  { name: 'Sieradz', area: :wielkopolska, realm_1444: :bohemia },
  { name: 'Silesia', area: :wielkopolska, realm_1444: :silesia },
  { name: 'Slesvig', area: :jutland, realm_1444: :holstein },
  { name: 'Sopron', area: :royal_hungary, realm_1444: :hungary },
  { name: 'Sousse', area: :tunisia, realm_1444: :tunis },
  { name: 'St. Gallen', area: :switzerland, realm_1444: :switzerland },
  { name: 'Steiermark', area: :austria, realm_1444: :austria },
  { name: 'Stettin', area: :pomerania, realm_1444: :pomerania, size: :large },
  { name: 'Stockholm', area: :svealand, realm_1444: :sweden, size: :large },
  { name: 'Stralsund', area: :pomerania, realm_1444: :pomerania },
  { name: 'Sundgau', area: :rhineland, realm_1444: :austria },
  { name: 'Sus', area: :southern_morocco, realm_1444: :morocco },
  { name: 'Tangiers', area: :northern_morocco, realm_1444: :morocco },
  { name: 'Tirol', area: :tirol, realm_1444: :austria },
  { name: 'Tlemcen', area: :algiers, realm_1444: :tlemcen, size: :large },
  { name: 'Toulouse', area: :languedoc, realm_1444: :france },
  { name: 'Treviso', area: :venetia, realm_1444: :venice },
  { name: 'Trier', area: :westphalia, realm_1444: :trier },
  { name: 'Tripoli', area: :tripolitania, realm_1444: :tunis },
  { name: 'Trondheim', area: :trondelag, realm_1444: :norway },
  { name: 'Tunis', area: :tunisia, realm_1444: :tunis, size: :large },
  { name: 'Ulaidh', area: :ireland, realm_1444: :ulaidh },
  { name: 'Ulm', area: :bavaria_swabia, realm_1444: :ulm },
  { name: 'Valencia', area: :aragon, realm_1444: :aragon, size: :large },
  { name: 'Venezia', area: :venetia, realm_1444: :venice, size: :large },
  { name: 'Verona', area: :venetia, realm_1444: :venice },
  { name: 'Vestjylland', area: :jutland, realm_1444: :denmark },
  { name: 'Wales', area: :wales_wessex, realm_1444: :england },
  { name: 'Wessex', area: :wales_wessex, realm_1444: :england },
  { name: 'Wien', area: :austria, realm_1444: :austria, size: :large },
  { name: 'Wittenberg', area: :saxony, realm_1444: :saxony },
  { name: 'York', area: :northumbria, realm_1444: :england },
  { name: 'Zagreb', area: :croatia_bosnia, realm_1444: :croatia, size: :large },
  { name: 'Zara', area: :dalmatia, realm_1444: :venice },
  { name: 'Zaragosa', area: :aragon, realm_1444: :aragon },
  { name: 'Zeeland', area: :netherlands, realm_1444: :holland }
]

provinces_data.each do |data|
  area = areas[data[:area]]

  if area.nil?
    Rails.logger.warn("Province '#{data[:name]}': area '#{data[:area]}' not found — skipping")
    next
  end

  size = case data[:size]
         when :large then 1
         else 0
         end

  Province.create!(
    name: data[:name],
    area: area,
    owner_realm_1444: data[:realm_1444] ? realms[data[:realm_1444]] : nil,
    owner_realm_1618: data[:realm_1618] ? realms[data[:realm_1618]] : nil,
    province_size: size,
    has_port: data[:has_port] || false
  )
end

puts "Seeded #{Religion.count} religions"
puts "Seeded #{TradeNode.count} trade nodes"
puts "Seeded #{Area.count} areas"
puts "Seeded #{Realm.count} realms"
puts "Seeded #{Province.count} provinces"
