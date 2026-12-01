# NovaSphere — infrastructure web multi-environnements sur AWS

Infrastructure web déployée sur AWS avec Terraform, en deux environnements isolés (**dev** et **prod**), livrée par GitHub Actions, sans aucun secret en clair.

Chaque environnement contient :

- un VPC sur deux zones de disponibilité (eu-west-3a et eu-west-3b), avec des subnets publics et sans NAT Gateway ;
- un Application Load Balancer (ALB) qui reçoit le trafic HTTP ;
- un groupe d'auto-scaling d'au moins 2 instances Amazon Linux 2023 (nginx), joignables uniquement depuis l'ALB ;
- un secret applicatif dans Parameter Store, lu par les instances au démarrage.

La page web affiche l'environnement, le nom de l'instance et « Secret chargé : oui » suivi d'une empreinte tronquée. **Jamais la valeur du secret.**

## Dépôts

| Dépôt | Rôle |
|---|---|
| [novasphere-projet](https://github.com/ismaelgbadamassi34/novasphere-projet) (celui-ci) | Environnements `envs/dev` et `envs/prod`, CI, documentation |
| [terraform-aws-novasphere-web](https://github.com/adam-gouard/terraform-aws-novasphere-web) | Module « pile web » : Security Groups, Launch Template, ALB, target group, listener, ASG. Appelé par tag (`ref=vX.Y.Z`) |

## Arborescence

```
.
├── envs/
│   ├── dev/          # environnement dev
│   │   ├── backend.tf                 state S3, clé novasphere/dev/..., verrou natif
│   │   ├── versions.tf                versions Terraform et provider, région, tags par défaut
│   │   ├── network.tf                 VPC (module du registre terraform-aws-modules/vpc)
│   │   ├── iam.tf                     rôle et profil des instances (lecture du secret de SON environnement)
│   │   ├── main.tf                    AMI Amazon Linux 2023 + appel du module web
│   │   ├── secrets.tf                 secret applicatif SSM en écriture seule (value_wo)
│   │   ├── variables.tf               environment, instance_type, app_secret (ephemeral)...
│   │   ├── outputs.tf                 alb_dns_name, vpc_id
│   │   └── terraform.tfvars.example   modèle ; terraform.tfvars n'est jamais commité
│   └── prod/         # mêmes fichiers ; seuls la clé du backend et les valeurs changent
├── scripts/creer-backend.sh   création du bucket de state (une seule fois)
├── .github/workflows/         CI : plan en PR, apply au merge, prod protégée, dérive
├── ARCHITECTURE.md  SECURITE.md  CONTRIBUTING.md  CADRAGE.md  RESTE_A_FAIRE.md
```

## 1. Prérequis

Sur le poste :

| Outil | Version | Vérification |
|---|---|---|
| Terraform | 1.14 ou plus | `terraform -version` |
| AWS CLI | 2.x | `aws --version` |
| Git | récent | `git --version` |
| checkov (facultatif, scan de sécurité) | 3.x | `checkov --version` (installation : `pip install checkov`) |

Côté comptes :

- un compte AWS, avec un utilisateur ou un rôle autorisé à créer VPC, EC2, ELB, Auto Scaling, IAM, SSM et S3 ;
- un compte GitHub, collaborateur du dépôt (droit d'écriture).

> **Contributeurs sans accès AWS** : pas besoin d'identifiants AWS. Vous lancez `terraform fmt` et `terraform validate` en local (voir la section 7), puis vous lisez le plan posté par la CI dans votre pull request.

## 2. Identifiants AWS (référent AWS uniquement)

Configurez la CLI avec un profil du compte du projet :

```bash
aws configure            # clé d'accès, clé secrète, région eu-west-3
aws sts get-caller-identity   # doit afficher le bon compte
```

Ne commitez jamais ces identifiants : ils restent dans `~/.aws/` sur votre poste.

## 3. Créer le bucket de state (une seule fois)

Le state Terraform est partagé dans un bucket S3 versionné, chiffré et privé. Il est créé à la CLI, pas par Terraform, pour éviter le problème de l'œuf et de la poule.

```bash
bash scripts/creer-backend.sh
# -> Bucket de state pret : novasphere-tfstate-<ID_DU_COMPTE> (region eu-west-3)
```

Si vous utilisez un autre compte AWS, reportez le nom du bucket dans `envs/dev/backend.tf` et `envs/prod/backend.tf`.

Chaque environnement a sa propre clé (`novasphere/dev/terraform.tfstate`, `novasphere/prod/terraform.tfstate`). Le verrou est natif S3 (`use_lockfile = true`) : deux `apply` simultanés sur le même environnement sont refusés.

## 4. Déployer l'environnement dev

```bash
cd envs/dev
cp terraform.tfvars.example terraform.tfvars   # environment = "dev"
```

Fournissez le secret applicatif **par une variable d'environnement**, jamais dans un fichier. Il n'est stocké ni dans le state ni dans le plan.

```bash
# Linux / macOS / Git Bash
read -rs TF_VAR_app_secret && export TF_VAR_app_secret
```
```powershell
# PowerShell
$env:TF_VAR_app_secret = Read-Host -MaskInput "Secret"
```

Puis :

```bash
terraform init
terraform plan -out=dev.tfplan
terraform apply dev.tfplan
```

Le secret doit rester défini dans la session au moment de l'`apply` : une variable `ephemeral` n'est pas enregistrée dans le fichier de plan.

## 5. Vérifier

```bash
terraform output alb_dns_name
```

Ouvrez `http://<alb_dns_name>` dans un navigateur. Prévoyez 2 à 3 minutes, le temps que les instances démarrent et passent les health checks. La page doit afficher :

```
novasphere
Environnement : dev
Instance : ip-10-0-x-x...
Secret chargé : oui 1a2b3c4d
```

Rechargez la page : le nom de l'instance change, l'ALB répartit bien la charge entre les instances.

Autres vérifications :

```bash
terraform plan                                  # doit annoncer "No changes" : rien n'a dérivé
terraform state pull | grep -i "app-secret"     # nom et version visibles, jamais la valeur
```

## 6. Déployer la prod

Mêmes étapes dans `envs/prod`, avec `environment = "prod"` et le secret de prod. En temps normal, la prod n'est **pas** déployée à la main : c'est la CI qui l'applique, après approbation (voir la section 8).

## 7. Contribuer (tous les membres)

Le travail se fait toujours par branche et pull request, jamais directement sur `main`. Le détail est dans [CONTRIBUTING.md](CONTRIBUTING.md).

```bash
git switch main && git pull
git switch -c feat/ma-modification
# ... modifications ...
cd envs/dev
terraform fmt
terraform init -backend=false     # sans identifiants AWS
terraform validate
cd ../..
git status                        # aucun .tfvars, .tfstate ni .terraform/
git add <fichiers> && git commit -m "message clair"
git push -u origin feat/ma-modification
```

Ouvrez ensuite la pull request sur GitHub : la CI y poste le plan en commentaire.

## 8. Chaîne de livraison (CI/CD)

Deux workflows GitHub Actions, dans `.github/workflows/` :

| Workflow | Déclencheur | Ce qu'il fait |
|---|---|---|
| `terraform-pr.yml` | Pull request vers `main` | Job `fmt` : `terraform fmt -check -recursive`. Puis jobs `plan (dev)` et `plan (prod)` : `init`, `validate`, `plan`, et le plan est **posté en commentaire de la PR** |
| `terraform-apply.yml` | Push sur `main` (c'est-à-dire un merge) | Job `apply-dev` : `plan -out=tfplan` puis `apply tfplan` (apply à partir du fichier de plan). Puis job `apply-prod`, **en attente d'approbation** (environnement GitHub `prod` protégé) |
| `terraform-apply.yml` | Lancement manuel | Job `drift` sur dev et prod : `plan -detailed-exitcode`. Code 0 = aucune dérive, code 2 = dérive détectée (le job échoue et l'affiche) |

Le cycle complet d'un changement :

1. Ouvrir une PR. Les checks `fmt`, `plan (dev)` et `plan (prod)` tournent, et deux commentaires « Plan Terraform : dev / prod » apparaissent dans la PR.
2. Un autre membre relit le code **et le plan**, puis approuve. Le merge est bloqué sans approbation : la protection de `main` (ruleset `protect-main`) s'applique aussi aux administrateurs.
3. Merge. Onglet **Actions** → run `terraform-apply` : `apply-dev` s'exécute.
4. `apply-prod` attend. Un relecteur de l'environnement `prod` ouvre le run, clique sur **Review deployments**, coche `prod`, puis **Approve and deploy**.
5. Vérifier les deux sites (section 5).

Lancer la détection de dérive : onglet **Actions** → workflow **terraform-apply** → **Run workflow** (branche `main`).

Authentification à AWS : **OIDC**. Aucune clé AWS n'est stockée dans GitHub : le workflow demande un jeton (`permissions: id-token: write`) et l'action `aws-actions/configure-aws-credentials` endosse le rôle dont l'ARN est dans la variable du dépôt `AWS_ROLE_ARN` (détails dans [SECURITE.md](SECURITE.md)).

Configuration du dépôt nécessaire :

| Type | Nom | Contenu |
|---|---|---|
| Variable | `AWS_ROLE_ARN` | ARN du rôle CI (`arn:aws:iam::725800966484:role/novasphere-ci`), pas un secret |
| Secret | `APP_SECRET_DEV` | Valeur du secret applicatif de dev, transmise par `TF_VAR_app_secret` |
| Secret | `APP_SECRET_PROD` | Valeur du secret applicatif de prod |
| Environnement | `prod` | Relecteurs requis : les autres membres de l'équipe |

Le rôle OIDC lui-même se crée une seule fois, à la main, depuis le dossier `bootstrap/` (`terraform init && terraform apply`).

## Extension : administration sans SSH

Les instances n'ont ni port 22 ouvert ni paire de clés. Elles s'administrent par **SSM Run Command** :

```bash
bash scripts/admin-ssm.sh dev     # ou prod
```

Le script redémarre nginx sur toutes les instances de l'environnement, puis affiche pour chacune : le statut de la commande, l'état de nginx, le code HTTP de la page locale et la présence du fichier du secret (jamais sa valeur). Il demande la CLI AWS configurée sur le compte du projet, avec les droits `ssm:SendCommand` et `ssm:ListCommandInvocations`.

Pour une session interactive sur une instance (diagnostic) : `aws ssm start-session --target <instance-id>`. Il faut pour cela le plugin Session Manager de la CLI AWS.

## 9. Détruire (à la fin de chaque session de travail)

L'ALB et les instances sont facturés à l'heure : **rien ne doit tourner entre deux sessions**. Le code redéploie tout en quelques minutes.

```bash
cd envs/prod && terraform destroy     # d'abord la prod si elle est déployée
cd ../dev   && terraform destroy
```

`TF_VAR_app_secret` doit être défini pour le destroy aussi : la variable n'a pas de valeur par défaut.

Le bucket de state n'est **pas** détruit : il garde l'historique des states.

## 10. Dépannage

| Symptôme | Cause probable | Que faire |
|---|---|---|
| `Error acquiring the state lock` | Un autre plan ou apply tourne déjà, ou un précédent a été interrompu | Attendre ; si rien ne tourne, `terraform force-unlock <ID>` |
| `No value for required variable "app_secret"` | `TF_VAR_app_secret` non défini | Voir la section 4 |
| Page « 502 Bad Gateway » | Instances pas encore prêtes | Attendre 2 à 3 minutes, vérifier l'état des cibles dans le target group |
| « Secret chargé : non » | Le paramètre SSM n'existe pas ou le rôle ne peut pas le lire | Vérifier le chemin `/novasphere/<env>/app-secret` et `iam.tf` |

