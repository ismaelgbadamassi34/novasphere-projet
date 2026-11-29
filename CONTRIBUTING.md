# Règles d'équipe

Ce document fixe la façon de travailler sur les deux dépôts du projet NovaSphere :

- `novasphere-projet` : environnements `dev` et `prod`, CI, documents ;
- `terraform-aws-novasphere-web` : module Terraform de la pile web, appelé par un tag.

On ne crée pas d'autre dépôt et on ne fait pas de fork : les commits ne compteraient pas et la CI ne fonctionnerait pas.

## Principes

1. **Jamais de travail directement sur `main`.** Elle est protégée par un ruleset : pull request obligatoire, une approbation, pas de force-push, règle appliquée aussi aux propriétaires.
2. **Chaque PR est relue par un autre membre** avant la fusion. On ne peut pas approuver sa propre PR.
3. **Chacun commite sous son propre compte GitHub et son vrai nom.** La contribution est lue dans l'historique : pas de commit "pour un autre" depuis un seul poste.
4. **Aucun secret dans le dépôt** : pas de valeur de secret, de `terraform.tfvars`, de `.tfstate`, de dossier `.terraform/`, de clé AWS ou de fichier `.pem`. Le `.gitignore` les exclut, mais on vérifie `git status` avant chaque commit.
5. **Le déploiement passe par la CI.** On peut déboguer en local, mais ce qui est présenté doit avoir été déployé par la chaîne.

## Circuit d'une tâche

```bash
git switch main && git pull
git switch -c feat/nom-de-la-tache
# modifications
terraform fmt -recursive
git add <fichiers>          # jamais « git add . » sans avoir relu git status
git commit -m "feat: message clair"
git push -u origin feat/nom-de-la-tache
```

Puis on ouvre une pull request vers `main`.

- Branches : `feat/…`, `fix/…`, `docs/…`.
- Messages de commit : un préfixe (`feat:`, `fix:`, `docs:`, `ci:`, `style:`) puis une phrase claire.
- Une PR = un sujet, avec une description courte (quoi, pourquoi, ce qui a été vérifié).

## Relecture

Le relecteur vérifie :

- le code correspond à la description de la PR ;
- aucun secret, aucun fichier interdit dans le diff ;
- le **plan** posté en commentaire par la CI : le titre indique **(OK)** ou **(ECHEC)** et le contenu doit être lu (jamais seulement la coche verte) ;
- pour une PR sur les environnements : le module est appelé au tag prévu (`?ref=vX.Y.Z`, jamais `main`), le même dans `dev` et `prod`.

Pour valider, on choisit **Approve** (pas "Comment"). Un relecteur qui demande des modifications choisit **Request changes** avec le détail.

## Intégration continue

- `terraform-pr.yml` : sur chaque PR, `fmt -check`, `validate` et `plan` de `dev` et `prod`, posté en commentaire.
- `terraform-apply.yml` : à la fusion sur `main`, apply de `dev` à partir du fichier de plan, puis apply de `prod` dans l'environnement GitHub `prod`, **protégé par une approbation**. Un job de dérive (`plan -detailed-exitcode`) se lance à la main.
- Authentification AWS par **OIDC** : `role-to-assume` (variable de dépôt `AWS_ROLE_ARN`), aucune clé AWS stockée. Permissions minimales par workflow, **jamais de `pull_request_target`**.
- Le secret applicatif est fourni par les secrets GitHub `APP_SECRET_DEV` et `APP_SECRET_PROD`, via une variable `ephemeral`, et écrit dans SSM en `value_wo`.
- **Une fusion lance un apply** : on fusionne une PR à la fois et on attend la fin du run (les runs sont mis en file).

## En cas de blocage

On colle le message d'erreur **complet** dans le groupe, avec le nom du job et de l'étape.
