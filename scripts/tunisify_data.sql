-- ============================================================
-- Tunisify all data: company, users, employees, partners
-- Run inside PostgreSQL: odoo database
-- ============================================================

BEGIN;

-- Tunisia country ID
DO $$ DECLARE tn_id INTEGER; BEGIN
  SELECT id INTO tn_id FROM res_country WHERE code = 'TN';

  -- ── 1. COMPANY ──────────────────────────────────────────────
  UPDATE res_company SET name = 'FLY' WHERE id = 1;
  UPDATE res_partner SET
    name = 'FLY',
    street = 'Zone Industrielle La Charguia',
    street2 = 'Rue du Lac Biwa',
    city = 'Tunis',
    zip = '1080',
    phone = '+216 71 800 100',
    email = 'contact@fly-transport.tn',
    website = 'https://www.fly-transport.tn',
    country_id = tn_id
  WHERE id = 1;

  -- Rename second company to match
  UPDATE res_company SET name = 'FLY Logistics' WHERE id = 2;
  UPDATE res_partner SET
    name = 'FLY Logistics', city = 'Tunis', country_id = tn_id,
    street = 'Zone Industrielle Ben Arous',
    phone = '+216 71 800 200'
  WHERE id = 41;

  -- ── 2. ADMIN USER (uid=2) → Omar Zairi ─────────────────────
  UPDATE res_partner SET
    name = 'Omar Zairi',
    email = 'zairiomar044@gmail.com',
    phone = '+216 71 800 101',
    city = 'Tunis',
    street = NULL,
    country_id = tn_id
  WHERE id = 3;

  -- ── 3. DEMO USER (uid=6) → Farah Jamoussi ──────────────────
  UPDATE res_partner SET
    name = 'Farah Jamoussi',
    email = 'farah.jamoussi@fly-transport.tn',
    phone = '+216 71 800 102',
    city = 'Tunis',
    street = NULL,
    country_id = tn_id
  WHERE id = 7;

  -- ── 4. PORTAL USER → Tunisian name ─────────────────────────
  UPDATE res_partner SET
    name = 'Ines Belhaj',
    email = 'ines.belhaj@client.tn',
    phone = '+216 73 500 200',
    city = 'Sousse',
    street = NULL,
    country_id = tn_id
  WHERE id = 8;

  -- ── 5. STOCK DEMO PARTNERS → Tunisian companies ────────────
  -- These are partners that came with stock Odoo demo data
  UPDATE res_partner SET name = 'Menuiserie Ben Youssef', city = 'Tunis', country_id = tn_id, street = 'Rue Ibn Khaldoun', phone = '+216 71 300 001' WHERE id = 9;
  UPDATE res_partner SET name = 'Societe El Baraka', city = 'Sfax', country_id = tn_id, street = 'Avenue Habib Bourguiba', phone = '+216 74 300 002' WHERE id = 10;
  UPDATE res_partner SET name = 'Meubles Sahara', city = 'Sousse', country_id = tn_id, street = 'Zone Industrielle Sidi Abdelhamid', phone = '+216 73 300 003' WHERE id = 11;
  UPDATE res_partner SET name = 'Materiaux Carthage', city = 'Bizerte', country_id = tn_id, street = 'Route de Menzel Bourguiba', phone = '+216 72 300 004' WHERE id = 12;
  UPDATE res_partner SET name = 'Groupe Jalloul', city = 'Kairouan', country_id = tn_id, street = 'Avenue de la Republique', phone = '+216 77 300 005' WHERE id = 13;
  UPDATE res_partner SET name = 'Interieur Mediterranee', city = 'Gabes', country_id = tn_id, street = 'Rue Farhat Hached', phone = '+216 75 300 006' WHERE id = 14;
  UPDATE res_partner SET name = 'Bois du Sud', city = 'Tozeur', country_id = tn_id, street = 'Avenue Abou El Kacem Chebbi', phone = '+216 76 300 007' WHERE id = 15;

  -- Contact persons for those companies → Tunisian names
  UPDATE res_partner SET name = 'Anis Ben Youssef', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 010' WHERE id = 16;
  UPDATE res_partner SET name = 'Riadh Hammami', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 011' WHERE id = 17;
  UPDATE res_partner SET name = 'Hichem Khelifi', city = 'Sfax', country_id = tn_id, phone = '+216 74 300 012' WHERE id = 18;
  UPDATE res_partner SET name = 'Nizar Bouaziz', city = 'Sfax', country_id = tn_id, phone = '+216 74 300 013' WHERE id = 19;
  UPDATE res_partner SET name = 'Sonia Mhiri', city = 'Sousse', country_id = tn_id, phone = '+216 73 300 014' WHERE id = 20;
  UPDATE res_partner SET name = 'Amine Tlili', city = 'Bizerte', country_id = tn_id, phone = '+216 72 300 015' WHERE id = 21;
  UPDATE res_partner SET name = 'Leila Bouzid', city = 'Gabes', country_id = tn_id, phone = '+216 75 300 016' WHERE id = 22;
  UPDATE res_partner SET name = 'Rania Saidi', city = 'Sousse', country_id = tn_id, phone = '+216 73 300 017' WHERE id = 23;
  UPDATE res_partner SET name = 'Wafa Chaabane', city = 'Kairouan', country_id = tn_id, phone = '+216 77 300 018' WHERE id = 24;
  UPDATE res_partner SET name = 'Houssem Dridi', city = 'Bizerte', country_id = tn_id, phone = '+216 72 300 019' WHERE id = 25;
  UPDATE res_partner SET name = 'Mariem Gharsalli', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 020' WHERE id = 26;
  UPDATE res_partner SET name = 'Tarek Sassi', city = 'Gabes', country_id = tn_id, phone = '+216 75 300 021' WHERE id = 27;
  UPDATE res_partner SET name = 'Salma Triki', city = 'Tozeur', country_id = tn_id, phone = '+216 76 300 022' WHERE id = 28;
  UPDATE res_partner SET name = 'Bilel Riahi', city = 'Sfax', country_id = tn_id, phone = '+216 74 300 023' WHERE id = 29;
  UPDATE res_partner SET name = 'Imen Mejri', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 024' WHERE id = 30;
  UPDATE res_partner SET name = 'Hatem Boughanmi', city = 'Kairouan', country_id = tn_id, phone = '+216 77 300 025' WHERE id = 31;
  UPDATE res_partner SET name = 'Mourad Jendoubi', city = 'Sousse', country_id = tn_id, phone = '+216 73 300 026' WHERE id = 32;
  UPDATE res_partner SET name = 'Sihem Ghannouchi', city = 'Gabes', country_id = tn_id, phone = '+216 75 300 027' WHERE id = 33;
  UPDATE res_partner SET name = 'Habib Ferchichi', city = 'Bizerte', country_id = tn_id, phone = '+216 72 300 028' WHERE id = 34;
  UPDATE res_partner SET name = 'Amira Karoui', city = 'Sfax', country_id = tn_id, phone = '+216 74 300 029' WHERE id = 35;
  UPDATE res_partner SET name = 'Lotfi Belhadj', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 030' WHERE id = 36;
  UPDATE res_partner SET name = 'Olfa Maalej', city = 'Kairouan', country_id = tn_id, phone = '+216 77 300 031' WHERE id = 37;
  UPDATE res_partner SET name = 'Fares Mbarki', city = 'Tozeur', country_id = tn_id, phone = '+216 76 300 032' WHERE id = 38;
  UPDATE res_partner SET name = 'Najet Bouslama', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 033' WHERE id = 39;
  UPDATE res_partner SET name = 'Sofien Ayari', city = 'Tunis', country_id = tn_id, phone = '+216 71 300 034' WHERE id = 40;

  -- Partners 42-61 (more stock demo contacts)
  UPDATE res_partner SET name = 'Zied Mahjoubi', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 001' WHERE id = 42;
  UPDATE res_partner SET name = 'Ghassen Snoussi', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 002' WHERE id = 43;
  UPDATE res_partner SET name = 'Farah Jamoussi', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 003' WHERE id = 44;
  UPDATE res_partner SET name = 'Raouf Kammoun', city = 'Sfax', country_id = tn_id, phone = '+216 74 400 004' WHERE id = 45;
  UPDATE res_partner SET name = 'Dorra Hidri', city = 'Sousse', country_id = tn_id, phone = '+216 73 400 005' WHERE id = 46;
  UPDATE res_partner SET name = 'Rim Baccouche', city = 'Bizerte', country_id = tn_id, phone = '+216 72 400 006' WHERE id = 47;
  UPDATE res_partner SET name = 'Sahar Ouertani', city = 'Gabes', country_id = tn_id, phone = '+216 75 400 007' WHERE id = 48;
  UPDATE res_partner SET name = 'Hamdi Bouazizi', city = 'Kairouan', country_id = tn_id, phone = '+216 77 400 008' WHERE id = 49;
  UPDATE res_partner SET name = 'Asma Mejbri', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 009' WHERE id = 50;
  UPDATE res_partner SET name = 'Moez Laabidi', city = 'Sfax', country_id = tn_id, phone = '+216 74 400 010' WHERE id = 51;
  UPDATE res_partner SET name = 'Manel Boukhris', city = 'Sousse', country_id = tn_id, phone = '+216 73 400 011' WHERE id = 52;
  UPDATE res_partner SET name = 'Karim Zouari', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 012' WHERE id = 53;
  UPDATE res_partner SET name = 'Hajer Chahed', city = 'Bizerte', country_id = tn_id, phone = '+216 72 400 013' WHERE id = 54;
  UPDATE res_partner SET name = 'Naceur Belkhodja', city = 'Gabes', country_id = tn_id, phone = '+216 75 400 014' WHERE id = 55;
  UPDATE res_partner SET name = 'Amal Gasmi', city = 'Kairouan', country_id = tn_id, phone = '+216 77 400 015' WHERE id = 56;
  UPDATE res_partner SET name = 'Chaker Mtiraoui', city = 'Tozeur', country_id = tn_id, phone = '+216 76 400 016' WHERE id = 57;
  UPDATE res_partner SET name = 'Sawsen Hamza', city = 'Tunis', country_id = tn_id, phone = '+216 71 400 017' WHERE id = 58;
  UPDATE res_partner SET name = 'Yassine Rezgui', city = 'Sfax', country_id = tn_id, phone = '+216 74 400 018' WHERE id = 59;
  UPDATE res_partner SET name = 'Hana Lamouchi', city = 'Sousse', country_id = tn_id, phone = '+216 73 400 019' WHERE id = 60;
  UPDATE res_partner SET name = 'Nour Abdelkafi', city = 'Bizerte', country_id = tn_id, phone = '+216 72 400 020' WHERE id = 61;

  -- ── 6. EMPLOYEES → rename the stock demo ones to Tunisian ──
  -- Employees 1-20 are stock demo, 21-28 are ours
  UPDATE hr_employee SET name = 'Omar Zairi' WHERE id = 1;
  UPDATE hr_employee SET name = 'Ghassen Snoussi' WHERE id = 2;
  UPDATE hr_employee SET name = 'Farah Jamoussi' WHERE id = 3;
  UPDATE hr_employee SET name = 'Raouf Kammoun', work_phone = '+216 71 500 001' WHERE id = 4;
  UPDATE hr_employee SET name = 'Dorra Hidri', work_phone = '+216 71 500 002' WHERE id = 5;
  UPDATE hr_employee SET name = 'Rim Baccouche', work_phone = '+216 71 500 003' WHERE id = 6;
  UPDATE hr_employee SET name = 'Sahar Ouertani', work_phone = '+216 71 500 004' WHERE id = 7;
  UPDATE hr_employee SET name = 'Hamdi Bouazizi', work_phone = '+216 71 500 005' WHERE id = 8;
  UPDATE hr_employee SET name = 'Asma Mejbri', work_phone = '+216 71 500 006' WHERE id = 9;
  UPDATE hr_employee SET name = 'Moez Laabidi', work_phone = '+216 71 500 007' WHERE id = 10;
  UPDATE hr_employee SET name = 'Manel Boukhris', work_phone = '+216 71 500 008' WHERE id = 11;
  UPDATE hr_employee SET name = 'Karim Zouari', work_phone = '+216 71 500 009' WHERE id = 12;
  UPDATE hr_employee SET name = 'Hajer Chahed', work_phone = '+216 71 500 010' WHERE id = 13;
  UPDATE hr_employee SET name = 'Naceur Belkhodja', work_phone = '+216 71 500 011' WHERE id = 14;
  UPDATE hr_employee SET name = 'Amal Gasmi', work_phone = '+216 71 500 012' WHERE id = 15;
  UPDATE hr_employee SET name = 'Chaker Mtiraoui', work_phone = '+216 71 500 013' WHERE id = 16;
  UPDATE hr_employee SET name = 'Sawsen Hamza', work_phone = '+216 71 500 014' WHERE id = 17;
  UPDATE hr_employee SET name = 'Yassine Rezgui', work_phone = '+216 71 500 015' WHERE id = 18;
  UPDATE hr_employee SET name = 'Hana Lamouchi', work_phone = '+216 71 500 016' WHERE id = 19;
  UPDATE hr_employee SET name = 'Nour Abdelkafi', work_phone = '+216 71 500 017' WHERE id = 20;

  -- ── 7. BULK: set all remaining partners to Tunisia ──────────
  UPDATE res_partner SET country_id = tn_id WHERE country_id IS NULL OR country_id != tn_id;

END $$;

COMMIT;
