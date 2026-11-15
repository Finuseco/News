# Comptes et rédaction

Cette reconstruction utilise les tables PostgreSQL existantes. Les écritures passent par une transaction renseignant `app.user_id`. Les triggers restent l’autorité pour les transitions, les signatures et la validation par deux personnes.

## Comptes

`POST /api/v1/auth/register` crée uniquement un lecteur avec `{email,password,displayName}`. Le mot de passe comporte entre 12 et 256 caractères. Les champs de rôle sont refusés. `POST /auth/login` accepte `{email,password}` ; les mauvaises adresses, mots de passe et comptes bloqués reçoivent la même erreur.

Le navigateur reçoit un cookie opaque HttpOnly, SameSite=Lax et Secure en production. Le client natif peut envoyer `X-Client-Platform:native` pour recevoir un jeton opaque, à conserver dans son stockage sécurisé et à fournir avec `Authorization: Bearer ...`. Seule son empreinte SHA-256 est enregistrée dans `refresh_tokens`.

`GET /auth/me` retourne `{data:{user}}`. `POST /auth/logout` révoque la session courante. `POST /auth/password` accepte `{oldPassword,newPassword}`, vérifie l’ancien mot de passe et la session, puis révoque toutes les autres sessions. Aucun mot de passe ni jeton n’est placé dans les journaux.

Le premier administrateur se crée avec `scripts/bootstrap-admin.js --email ... --name ...`, mot de passe transmis par l’entrée standard ou par `ADMIN_PASSWORD` pour cette seule commande. Aucun compte initial ou mot de passe par défaut n’est fourni. La commande refuse de créer un deuxième premier administrateur.

## Rôles et publication

- `author` crée des brouillons et ne modifie que ses brouillons ou demandes de corrections.
- `reviewer` lit la rédaction et peut vérifier les soumissions selon les transitions de la base.
- `publisher` publie ou programme les articles validés.
- `moderator` est réservé aux outils de modération.
- `admin` gère comptes, rôles et tarification, et peut modifier tous les articles.

La base interdit la validation d’un article par son propre auteur lorsque le réglage des quatre yeux est actif. Le rôle administrateur ne désactive pas cette règle. Les corrections demandées nécessitent un commentaire.

## Routes d’administration

| Route | Méthodes |
|---|---|
| `/api/v1/admin/dashboard` | GET |
| `/api/v1/admin/articles` | GET, POST |
| `/api/v1/admin/articles/:id` | GET, PATCH |
| `/api/v1/admin/articles/:id/transition` | POST |
| `/api/v1/admin/articles/:id/access` | PATCH, administrateur |
| `/api/v1/admin/articles/:id/revisions` | GET |
| `/api/v1/admin/users` | GET, POST, administrateur |
| `/api/v1/admin/users/:id` | PATCH, administrateur |

Les DTO d’articles utilisent les champs camelCase : `title`, `slug`, `summary`, `blocks`, `languageCode`, `sectionId`, `geoScope`, `countryCode`, `continentCode`, `coverMediaId`, `seoTitle`, `seoDescription`, `canonicalUrl`, `seoNoindex`, `allowComments`, `isFeatured` et `isBreaking`. Le serveur calcule le texte de recherche depuis les blocs validés ; un corps HTML arbitraire est refusé. Le statut et les prix ne peuvent pas être injectés par la route de sauvegarde.

Chaque PATCH d’article exige le jeton `expectedUpdatedAt` exactement comme reçu dans `updatedAt`. La ligne est verrouillée puis le jeton comparé par PostgreSQL ; un conflit répond `409 EDIT_CONFLICT`. Le slug d’un article déjà publié ne change plus. Les versions sont lisibles avec la route de révisions.

Une transition reçoit `{status,comment,scheduledAt,expectedUpdatedAt}`. `scheduledAt` doit être une date future pour une programmation. La route `/access` reçoit `{accessLevel,priceAmount,priceCurrency,expectedUpdatedAt}` ; un article gratuit remet le prix et la devise à `null`. Le paiement en ligne est un raccordement distinct.

Les comptes peuvent être créés avec `{email,password,displayName,roles}` et modifiés avec `{roles,status,statusReason,suspendedUntil}`. Le service refuse la suspension de son propre compte et le retrait ou blocage du dernier administrateur actif. Ces mutations sont sérialisées et auditées.

La sécurité des mutations web dépend aussi du contrôle d’origine et de la limitation de débit intégrés par le serveur principal. Cette reconstruction n’a pas encore été validée sur une instance PostgreSQL ni dans un navigateur ; les tests présents sont des contrôles applicatifs en mémoire et de cryptographie.
