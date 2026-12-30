insert into public.drones
  (id, name, label, description, endurance_min, speed_kmh, camera_mp, rotors)
values
  ('sparrow_s4','Sparrow S4','Light',
   'Light and nimble for small plots', 30, 50, 20, 4),
  ('kestrel_h6','Kestrel H6','Balanced',
   'Six rotors and a multispectral eye', 38, 64, 48, 6),
  ('condor_x8','Condor X8','Big farms',
   'Maps whole farms in one go', 45, 50, 61, 8);

insert into public.farms (id, name, config) values (
  'ferme_principale', 'Ferme Brigi', '{
    "heliport": {"x": 0, "z": 0},
    "parcelles": [{"nom": "North Wheat", "culture": "ble",
      "x": 0, "z": -40, "largeur": 30, "longueur": 24, "couleur": "#C9B458"}],
    "etang": {"x": 30, "z": -20, "rayon": 6},
    "trajet": [[0,0], [-25,-15], [-20,-45], [25,-45], [20,-15], [0,-30]],
    "anomalies": [
      {"type": "pest", "x": -8, "z": -36, "rayon": 4},
      {"type": "unhealthy", "x": 6, "z": -44, "rayon": 5},
      {"type": "other", "x": 9, "z": -33, "rayon": 3}]
  }'::jsonb);

insert into public.announcements (title, name, message, month, day) values (
  'Joyeux anniversaire !',
  'Monsieur Gaëtan MVIBUNDULU',
  'Toute l’équipe Brigi+ Scan vous souhaite une merveilleuse journée.',
  12, 30);