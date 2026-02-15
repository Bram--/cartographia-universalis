# db/seeds.rb

# Religions
religions = {
  catholic: Religion.create!(name: 'Catholic'),
  muslim: Religion.create!(name: 'Muslim'),
  orthodox: Religion.create!(name: 'Orthodox'),
  diverse: Religion.create!(name: 'Diverse')
}

# Areas
areas = {
  east_anglia: Area.create!(name: 'East Anglia', religion_1444: religions[:catholic], religion_1618: religions[:catholic]),
  prussia: Area.create!(name: 'Prussia', religion_1444: religions[:catholic], religion_1618: religions[:catholic]),
  tunisia: Area.create!(name: 'Tunisia', religion_1444: religions[:muslim], religion_1618: religions[:muslim])
}

# Realms
realms = {
  england: Realm.create!(name: 'England', capital_area: areas[:east_anglia]),
  teutonic_order: Realm.create!(name: 'Teutonic Order', capital_area: areas[:prussia]),
  tunis: Realm.create!(name: 'Tunis', capital_area: areas[:tunisia])
}

# Provinces
Province.create!(name: 'London', area: areas[:east_anglia], owner_realm_1444: realms[:england], size: :large, has_port: false)
Province.create!(name: 'Oxford', area: areas[:east_anglia], owner_realm_1444: realms[:england], has_port: false)
Province.create!(name: 'Danzig', area: areas[:prussia], owner_realm_1444: realms[:teutonic_order], size: :large, has_port: true)
Province.create!(name: 'Kulm', area: areas[:prussia], owner_realm_1444: realms[:teutonic_order], has_port: false)
Province.create!(name: 'Tunis', area: areas[:tunisia], owner_realm_1444: realms[:tunis], size: :large, has_port: true)
Province.create!(name: 'Sousse', area: areas[:tunisia], owner_realm_1444: realms[:tunis], has_port: true)
