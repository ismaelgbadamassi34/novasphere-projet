# RESTE_A_FAIRE.md — reste-à-faire nominatif

État au 29/11/2026. Rendu : tag `rendu-final` posé **avant le lundi 30/11/2026 à 18h59**.
Chaque item est porté par un membre et coché quand la pull request correspondante est fusionnée.

## Déjà fait

- [x] Bucket de state S3 versionné, chiffré, privé, verrou natif — Mohammed
- [x] Environnement dev (backend, réseau, IAM des instances, appel du module) — Mohammed (PR #1)
- [x] Module « pile web » publié en v0.1.0 puis v0.1.1 (correctif de description) — Adam, Julian
- [x] Déploiement de dev de bout en bout en v0.1.1, dev répond via l'ALB — Mohammed
- [x] Rôle OIDC de la CI `novasphere-ci` créé dans AWS, sans clé stockée — Mohammed (code en PR #4, à fusionner)
- [x] SECURITE.md : secrets, IAM, scan checkov traité — Maurice (PR #2)
- [x] README.md : déploiement de zéro — Maurice (PR #3)
- [x] Secret applicatif dev en écriture seule (`secrets.tf`) — Maurice (PR #5, à relire et fusionner)

## Mohammed (référent AWS)

- [ ] Créer `envs/prod` (mêmes fichiers que dev ; seuls la clé du backend et `terraform.tfvars` changent)
- [ ] Créer les secrets du dépôt `APP_SECRET_DEV` et `APP_SECRET_PROD`, et la variable `AWS_ROLE_ARN`
- [ ] Inviter Adam comme collaborateur admin du dépôt projet
- [ ] Corriger l'escalade de privilèges du rôle CI (`iam:*` sur `novasphere-*` inclut `novasphere-ci`)
- [ ] Détruire l'infrastructure à la fin de chaque session de travail
- [ ] Jour J : session AWS ouverte, CI fonctionnelle avant le passage

## Adam (référent Git, CI/CD)

- [ ] `terraform-pr.yml` : fmt -check, validate, plan posté en commentaire de PR
- [ ] `terraform-apply.yml` : apply dev depuis le fichier de plan, apply prod derrière l'environnement `prod`, job de dérive (`plan -detailed-exitcode`)
- [ ] `TF_VAR_app_secret` dans les jobs plan **et** apply
- [ ] Protection de `main` effective, appliquée aussi aux admins ; environnement `prod` avec relecteurs requis
- [ ] CONTRIBUTING.md

## Julian (module et configuration)

- [ ] Validation sur `min_size` (au moins 2) dans le module
- [ ] README du module : rôle, entrées, sorties, exigence d'une image Amazon Linux 2023
- [ ] Nouveau tag du module si besoin, appelé au même tag par dev et prod

## Maurice (sécurité et documentation)

- [ ] `secrets.tf` dans `envs/prod`
- [ ] ARCHITECTURE.md, CADRAGE.md, RESTE_A_FAIRE.md
- [ ] Compléter la section CI du README quand les workflows sont fusionnés
- [ ] Vérifications finales : `terraform state pull` sans secret, logs de CI masqués, page « Secret chargé : oui » ; reporter dans SECURITE.md (section 7)

## Toute l'équipe

- [ ] Relire au moins une PR d'un autre membre
- [ ] Préparer la PR de démonstration (un changement visible sur la page)
- [ ] Chacun sait expliquer les 6 composantes (A à F) : tirage au sort en soutenance
- [ ] `terraform plan` vide sur dev et prod avant le gel
- [ ] Tag `rendu-final` posé avant le 30/11 18h59

Signatures : Mohammed ______ Adam ______ Julian ______ Maurice ______
