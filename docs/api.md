# API éditoriale Lacruche.cd

Préfixe `/api/v1`. Les mutations web utilisent le cookie de session, une origine égale à `SITE_URL`, `X-Requested-With: XMLHttpRequest` et un corps `application/json`. Aucun CORS permissif n’est activé. Les clients natifs obtiennent un jeton opaque avec `X-Client-Platform:native` et utilisent `Authorization: Bearer ...`.

Les listes renvoient `{data:[],meta:{total,page,limit}}` quand elles sont paginées. Les détails et catalogues renvoient `{data:...}`. Les erreurs renvoient `{error:{code,message}}`, sans détails PostgreSQL internes.

## Lectures

- `GET /health`, `/home`, `/articles`, `/articles/:slug?lang=fr`, `/categories`, `/geography`, `/media?type=video|audio`, `/channels?type=tv|radio|tnt`, `/channels/:id/streams`, `/banners?placement=homepage`.
- Articles : `category`, `q`, `country`, `continent`, `language`, `page`, `limit` (maximum 50). La recherche inspecte les titres et résumés publics uniquement.
- `GET /articles/:slug/comments` retourne uniquement les commentaires approuvés. `POST` crée un commentaire en attente, si le lecteur peut lire l’article et si les commentaires sont ouverts. Corps : `{body,parentId?}` ; `lang` ou `language` choisit la langue.

Le détail d’un article passe par la vue publiée et les fonctions `article_content_for`/`article_blocks_for` dans une seule requête. Il contient `body:string[]`, `blocks:[]`, `requiresAccess` et les métadonnées. Le lecteur premium non autorisé reçoit seulement l’extrait public et un tableau de blocs vide. Les médias d’un épisode premium sont sélectionnés par `episode_media_for`.

## Comptes et rédaction

Voir [admin-api.md](admin-api.md) pour les contrats des comptes, de l’édition, des rôles et du circuit de publication. L’administration est disponible sur `/admin`.

## Modération, accès et catalogues

| Routes | Méthodes et droits |
|---|---|
| `/admin/comments?status=pending` | GET, modérateur/administrateur |
| `/admin/comments/:id` | PATCH `{status,reason}`, décision approved/rejected/spam |
| `/admin/access-grants` | GET/POST, administrateur ; création `{userId,contentType,contentId,expiresAt?}` |
| `/admin/access-grants/:id` | DELETE, révocation administrateur |
| `/admin/taxonomies` | GET ; `{sections,continents,countries}`, équipe rédactionnelle |
| `/admin/sections` et `/:id` | POST/PATCH, administrateur ; slug/name/description/parentId/isActive + champs SEO |
| `/admin/continents` et `/:code` | POST/PATCH, administrateur ; code/nameFr/nameEn/position/isActive + SEO |
| `/admin/countries` et `/:code` | POST/PATCH, administrateur ; code/continentCode/nameFr/nameEn/isActive + SEO |
| `/admin/media` et `/:id` | GET/POST/PATCH ; équipe éditoriale ; modifications réservées à l’auteur du média ou l’administrateur |
| `/admin/channels`, `/admin/streams`, `/admin/partners`, `/admin/sources` et `/:id` | GET/POST/PATCH, administrateur |
| `/admin/banners` et `/:id` | GET/POST/PATCH, administrateur |

Les champs SEO des classements sont `seoTitle`, `seoDescription`, `canonicalUrl` et `seoNoindex`. Les rubriques peuvent avoir un parent ; une hiérarchie circulaire est refusée.

Média : `{kind,provider,url,thumbnailUrl,altText,caption,credit,mimeType,durationSeconds}`. Les URL sont HTTPS. Cette route enregistre une référence ; elle ne téléverse pas de fichier.

Chaîne : `{name,slug,kind,ownership,partnerId,countryCode,languageCode,description,logoUrl,isActive,isFeatured,sortOrder}`. Flux : `{channelId,title,description,protocol,streamUrl,thumbnailUrl,status,startsAt,endsAt,isPrimary,requiresAuth,isGeoRestricted}`. Les flux authentifiés et géorestreints ne sont pas publiés sans les contrôles nécessaires.

Partenaire : `{name,slug,websiteUrl,contactEmail,logoUrl,isActive}`. Source : `{partnerId,name,format,endpointUrl,defaultSectionId,defaultCountryCode,channelId,fetchIntervalMinutes,isActive}`. L’enregistrement d’une source ne déclenche aucune collecte.

Bannière : `{name,title,body,imageUrl,linkUrl,placement,isActive,startsAt,endsAt,position}`. Le placement `homepage` est rendu sur l’accueil à sa période d’activation.

Les catalogues de gestion sont bornés à 100 éléments par réponse dans cette version. Les formulaires d’administration des catalogues restent à compléter ; leurs API sont disponibles.

## Exploitation

`db/backend.sql` sert à une installation neuve ; une base existante utilise les migrations seules. `npm run jobs:run` publie les contenus programmés et lève les suspensions échues.

Les paiements répondent `503 PAYMENT_NOT_CONFIGURED` jusqu’à l’intégration d’un prestataire. Les lecteurs ne peuvent ni modifier un prix ni s’accorder un accès. La production doit être validée sur PostgreSQL et dans le navigateur ; les tests présents ne remplacent pas ces vérifications.
