# CADRAGE.md — fiche de cadrage de l'équipe

**Équipe** : 5 — **Classe** : 5SRCA

| Membre | Rôle | Compte GitHub |
|---|---|---|
| Mouhamed | Référent AWS — compte AWS, state, environnements dev et prod | ismaelgbadamassi34 |
| Adam | Référent Git — CI/CD (GitHub Actions), réglages du dépôt | adam-gouard |
| Julian | Module « pile web » et configuration des instances | JulianDC07 |
| Maurice | Sécurité, secrets et documentation | TensPao |

**Compte AWS de l'équipe** : compte du projet `725800966484`, région `eu-west-3`, porté par Mouhamed. L'intervenant a autorisé ce compte à la place du Learner Lab.
**Suppléant** : Adam — si le référent manque, il crée son propre bucket de state (`scripts/creer-backend.sh`), redéploie depuis le code dans son compte AWS (rôle OIDC via `bootstrap/`) et remplace la variable `AWS_ROLE_ARN` et les secrets du dépôt.

**Dépôts publics** : projet [ismaelgbadamassi34/novasphere-projet](https://github.com/ismaelgbadamassi34/novasphere-projet) ; module [adam-gouard/terraform-aws-novasphere-web](https://github.com/adam-gouard/terraform-aws-novasphere-web). Collaborateurs : les membres et l'intervenant, personne d'autre (ils ont accès à la CI).

## Le contexte

**NovaSphere** : une application web dont l'équipe garde le contexte du cours.
Les instances servent une **page statique nginx** qui affiche le nom de l'environnement, le nom de l'instance qui répond et la preuve que le secret applicatif est chargé (« Secret chargé : oui » et une empreinte tronquée, jamais la valeur).
Deux environnements : **dev**, déployé automatiquement au merge, et **prod**, déployé après approbation.

## L'extension choisie (une seule)

**Administration sans SSH** : une opération d'administration scriptée par SSM Run Command (`scripts/admin-ssm.sh`), et aucune paire de clés dans le code.

Ce qu'elle exige en plus du socle : aucune ressource facturée en plus. L'agent SSM est préinstallé sur Amazon Linux 2023, le profil des instances a déjà `AmazonSSMManagedInstanceCore` et la sortie HTTPS 443 est ouverte. Coût horaire : nul. Temps estimé : une heure (script et documentation).

## Ce que l'équipe écarte, et pourquoi

| Écarté | Pourquoi |
|---|---|
| NAT Gateway, subnets privés | Coût horaire ; les instances sont protégées par leur Security Group |
| HTTPS | Pas de nom de domaine, donc pas de certificat public ACM |
| Base de données RDS | Coût et temps, hors besoin d'une page statique |
| Workspaces Terraform | Refusés par le cahier des charges ; répertoires `envs/dev` et `envs/prod` |
| SSH et paires de clés | Administration par Session Manager, aucun port ouvert |
| Secrets Manager | Parameter Store (SecureString) suffit et ne coûte rien |

## Validation

Validée par l'intervenant le [DATE] : [ ] telle quelle [ ] réduite à : [À COMPLÉTER]
