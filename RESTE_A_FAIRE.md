# RESTE_A_FAIRE.md — reste-à-faire nominatif

État au 29/11/2026, 16h. Rendu : tag `rendu-final` posé **avant le lundi 30/11/2026 à 18h59**.
Chaque item est porté par un membre et coché quand la pull request correspondante est fusionnée.

## Déjà fait

- [x] Bucket de state S3 versionné, chiffré, privé, verrou natif — Mouhamed
- [x] Environnement dev (backend, réseau, IAM des instances, appel du module) — Mouhamed (PR #1)
- [x] Module « pile web » publié en v0.1.0 puis v0.1.1 (correctif de description) — Adam, Julian
- [x] Déploiement de dev de bout en bout en v0.1.1, dev répond via l'ALB — Mouhamed
- [x] Rôle OIDC de la CI `novasphere-ci` créé dans AWS, sans clé stockée — Mouhamed (PR #4)
- [x] SECURITE.md : secrets, IAM, scan checkov traité — Maurice (PR #2)
- [x] README.md : déploiement de zéro — Maurice (PR #3)
- [x] Secret applicatif dev en écriture seule (`secrets.tf`) — Maurice (PR #5)
- [x] Environnement prod (même code que dev, seule la clé du state change) — Mouhamed (PR #8)
- [x] Secrets du dépôt `APP_SECRET_DEV` / `APP_SECRET_PROD` et variable `AWS_ROLE_ARN` — Mouhamed
- [x] Rôle CI : `sub` au format immuable et escalade IAM corrigée (droits limités à `novasphere-*-web`) — Mouhamed (PR #4)
- [x] Workflows `terraform-pr.yml` et `terraform-apply.yml` — Adam (PR #9)
- [x] Protection de `main` (ruleset `protect-main`) — Adam
- [x] Secret applicatif prod (`secrets.tf`) — Maurice (PR #10, en relecture)
- [x] README du module — Maurice (PR #4 du dépôt module, en relecture)

## Mouhamed (référent AWS)

- [ ] Lancer une fois `scripts/admin-ssm.sh dev` (démonstration de l'extension) et partager la sortie
- [ ] Détruire l'infrastructure à la fin de chaque session de travail
- [ ] Jour J : compte AWS prêt, CI fonctionnelle avant le passage

## Adam (référent Git, CI/CD)

- [ ] Fournir `environment` à la CI (`TF_VAR_environment`) dans les jobs plan, apply et dérive : `terraform.tfvars` n'est pas commité
- [ ] Ne plus masquer l'échec du plan dans le pipe `| tee plan.txt` (`shell: bash` pour activer pipefail)
- [ ] Environnement `prod` avec relecteurs requis
- [ ] CONTRIBUTING.md

## Julian (module et configuration)

- [ ] Validation sur `min_size` (au moins 2) dans le module
- [ ] Nouveau tag du module si besoin, appelé au même tag par dev et prod

## Maurice (sécurité et documentation)

- [x] Extension « Administration sans SSH » : `scripts/admin-ssm.sh` et documentation
- [x] CADRAGE.md : équipe, classe, suppléant, extension
- [ ] Vérifications finales : `terraform state pull` sans secret, logs de CI masqués, page « Secret chargé : oui » ; reporter dans SECURITE.md (section 7)

## Toute l'équipe

- [ ] Relire au moins une PR d'un autre membre
- [ ] Préparer la PR de démonstration (un changement visible sur la page)
- [ ] Chacun sait expliquer les 6 composantes (A à F) : tirage au sort en soutenance
- [ ] `terraform plan` vide sur dev et prod avant le gel
- [ ] Tag `rendu-final` posé avant le 30/11 18h59

Signatures : Mouhamed ______ Adam ______ Julian ______ Maurice ______
