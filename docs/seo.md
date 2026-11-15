# SEO et rédaction

Les pages d’articles sont rendues côté serveur sur `/articles/:slug`. Les liens d’une autre langue conservent `?lang=en`, par exemple. Le français reste la valeur par défaut.

Configurer `SITE_URL` avec l’origine HTTPS définitive. Les URL publiques ne sont jamais construites depuis un en-tête Host fourni par un visiteur. Les articles comportent titre SEO, description, URL canonique, Open Graph, miniature, carte Twitter, `NewsArticle` et `BreadcrumbList`.

Un article premium verrouillé ne transmet jamais son corps complet ni ses blocs au rendu, même si la couche de lecture fournit ces valeurs par erreur. Seule une autorisation explicite `requiresAccess:false` permet la lecture complète. Les pages d’articles ont `Cache-Control:private,no-store`.

Les routes disponibles sont `/robots.txt`, `/sitemap.xml`, `/sitemaps/articles-N.xml`, `/sitemaps/taxonomies.xml`, `/news-sitemap.xml` et `/rss.xml`. Les sitemaps d’articles sont paginés par 1 000 entrées. Le RSS contient des résumés publics et des miniatures, jamais les corps premium. Le sitemap News retient les publications des dernières 48 heures.

Les archives `/categorie/:slug`, `/continent/:code` et `/pays/:code` contiennent des liens et résumés rendus côté serveur. La recherche `/recherche?q=...` est exclue de l’indexation. Les démonstrations sont noindex et leur robots interdit l’exploration ; aucun exemple ne figure dans leurs flux.

Les textes, attributs, XML et JSON-LD sont échappés. Les canoniques externes sont exclus des sitemaps d’articles et du RSS. L’indexation réelle, le domaine et les résultats des moteurs doivent être vérifiés après déploiement ; aucun classement ne peut être garanti.

## Administration

`/admin` utilise les mêmes comptes que l’API. Les auteurs créent et modifient leurs brouillons ; les relecteurs et publicateurs appliquent les étapes permises par le serveur. La modification du prix et des rôles est réservée aux administrateurs. L’éditeur propose des blocs de texte, intertitre, citation, image, vidéo, YouTube, Facebook, lien, WhatsApp, bouton et bannière. Il n’exécute pas de HTML fourni par l’utilisateur.

Les écrans comprennent liste des articles, édition, transitions, gratuit/premium, révisions, comptes/rôles et modération. Ils reflètent `canEdit` et `allowedTransitions`, tandis que le serveur reste l’autorité. Les conflits d’édition sont signalés via le jeton `expectedUpdatedAt`.

Cette reconstruction a ses propres tests dans `test/seo.test.js`. Elle ne rétablit pas les anciennes suites perdues et n’a pas été vérifiée dans un navigateur réel.
