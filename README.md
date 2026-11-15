# Lacruche.cd — site web et cœur éditorial

Cette version ajoute au site responsive un backend PostgreSQL, une administration et des pages d’articles rendues côté serveur. Le schéma original `db/schema.sql` et ses référentiels restent conservés.

## Installation

Node.js 22.9 ou plus récent et PostgreSQL 16 sont requis pour les comptes et publications réelles.

```bash
npm install
cp .env.example .env
```

Configurer `DATABASE_URL` et l’origine du site `SITE_URL`. En production, utiliser `NODE_ENV=production` et une origine HTTPS. Sans PostgreSQL configuré, le site sert seulement ses articles de démonstration ; l’administration répond explicitement 503 et n’enregistre aucune fausse publication.

Pour une base neuve :

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/backend.sql
```

Le fichier SQL unique contient le schéma, les données de référence et la migration éditoriale. Pour une base existante initialisée avec le schéma d’origine, appliquer seulement `db/migrations/002_editorial.sql`. Ne pas rejouer le fichier complet sur une base existante. Sauvegarder la base et tester la migration sur une copie avant mise en service.

Créer le premier administrateur, mot de passe transmis par l’entrée standard ou `ADMIN_PASSWORD` pour cette commande uniquement :

```bash
npm run admin:bootstrap -- --email admin@votre-domaine.cd --name Administrateur
npm start
```

Aucun compte ou mot de passe par défaut n’est livré. Le premier administrateur reçoit aussi le rôle auteur. La validation par une autre personne reste obligatoire lorsque la règle des quatre yeux est activée. Le site démarre sur `http://localhost:3000`, l’administration sur `/admin`.

## Fonctionnalités

- Comptes lecteurs, sessions opaques hachées, mots de passe scrypt, cookies HttpOnly et jetons Bearer pour un futur client natif.
- Auteurs/journalistes, relecteurs, publicateurs, modérateurs et administrateurs. Création et blocage de comptes, attribution des rôles, conservation du dernier administrateur actif.
- Brouillon, soumission, corrections motivées, validation, programmation, publication et archivage selon les transitions PostgreSQL. Historique de révisions et détection des conflits de sauvegarde.
- Éditeur à blocs : paragraphes, intertitres, citations, images/vidéos par URL, YouTube, Facebook, liens, WhatsApp, boutons et bannières. Aucun HTML arbitraire n’est exécuté.
- Articles gratuits ou premium, prix gérés par un administrateur, extraits publics et attribution/révocation individuelle d’un accès. Les blocs payants ne sont jamais transmis à un lecteur verrouillé.
- Commentaires authentifiés en attente de modération, réponses liées au même article et fermeture des commentaires.
- API de gestion des rubriques, pays, continents, médias par URL, bannières, partenaires, chaînes, flux et sources. L’interface d’administration couvre les articles, comptes et commentaires ; les autres catalogues se gèrent par l’API documentée.
- Pages SEO avec contenu lisible sans JavaScript, canoniques, Open Graph, miniature, NewsArticle/BreadcrumbList, RSS de résumés, sitemaps paginés et sitemap Google News. Archives par catégorie, continent et pays. Les démonstrations, recherches et outils administratifs sont exclus de l’indexation.

Les publications programmées et fins de suspension nécessitent une tâche serveur toutes les minutes :

```bash
npm run jobs:run
```

## Raccordements restant à réaliser

Le paiement en ligne, les collecteurs automatiques RSS/API/XMLTV/YouTube, le téléversement binaire et le transcodage ne sont pas livrés dans cette reconstruction. Les routes de paiement refusent explicitement l’opération tant qu’un prestataire n’est pas intégré. Les accès premium manuels, les médias par URL et la configuration des sources existent déjà ; aucun flux externe n’est annoncé comme actif sans configuration.

La synchronisation native, les notifications push et le dépôt React Native `news-mobile` restent la phase suivante. Le domaine, le certificat, les sauvegardes et le déploiement du service PostgreSQL doivent être raccordés sur l’hébergement réel.

## Vérification

```bash
npm test
node scripts/build-schema.js --check
```

La reconstruction actuelle passe **51 tests** : lectures de démonstration existantes, authentification, autorisations, blocs, protection des mutations, projections premium et SEO. Les tests utilisent des gestionnaires HTTP en mémoire et des doubles PostgreSQL. Cette reconstruction n’a pas été exécutée sur PostgreSQL réel ni vérifiée dans un navigateur ; les anciens résultats de tests réalisés avant la perte de l’environnement ne sont pas revendiqués pour ce nouveau code.

Voir [l’API](docs/api.md), [les comptes et publications](docs/admin-api.md) et [le SEO](docs/seo.md). Le modèle d’origine et ses mentions de licence restent conservés dans le dépôt.
