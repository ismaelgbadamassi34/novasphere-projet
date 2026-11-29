# ARCHITECTURE.md — NovaSphere

## Schéma

```
                         Internet
                            │  HTTP :80
            ┌───────────────▼────────────────────────────┐
            │ VPC novasphere-<env> 10.0.0.0/16 (eu-west-3)│
            │                                              │
            │   ┌──────── ALB (SG alb : 80 depuis 0.0.0.0/0)│
            │   │  listener :80 → target group (health /)   │
            │   ▼                              ▼            │
            │ subnet public 10.0.1.0/24   subnet public 10.0.2.0/24
            │   eu-west-3a                  eu-west-3b      │
            │ ┌───────────┐               ┌───────────┐     │
            │ │ EC2 nginx │   ASG min 2   │ EC2 nginx │     │
            │ │ SG web :  │◄─ Launch ────►│ IMDSv2    │     │
            │ │ 80 depuis │   Template    │ pas de SSH│     │
            │ │ SG alb    │               │           │     │
            │ └─────┬─────┘               └─────┬─────┘     │
            └───────┼───────────────────────────┼───────────┘
                    │ ssm:GetParameter (rôle novasphere-<env>-web)
                    ▼
       Parameter Store /novasphere/<env>/app-secret (SecureString)

  Terraform state : s3://novasphere-tfstate-725800966484
                    novasphere/dev/…  novasphere/prod/…  novasphere/bootstrap/…
  CI : GitHub Actions ──OIDC──▶ rôle novasphere-ci (aucune clé stockée)
```

Deux environnements identiques (**dev** et **prod**), chacun avec son propre VPC, son ALB, son ASG, son rôle IAM, son secret et son state. Ils ne diffèrent que par les variables (`environment`, `instance_type`), la clé du backend, le secret GitHub qui alimente `TF_VAR_app_secret` et l'environnement GitHub protégé pour la prod.

## Décisions et alternatives écartées

| Décision | Alternative écartée | Raison |
|---|---|---|
| Compte AWS du projet, région eu-west-3 | Learner Lab (us-east-1) | Autorisé par l'intervenant. Permet de vrais rôles IAM par environnement et un fournisseur OIDC pour la CI |
| Deux répertoires `envs/dev` et `envs/prod` | Workspaces Terraform | Refusés par le cahier des charges. Des répertoires rendent l'environnement visible dans le code et isolent les states |
| Module « pile web » de l'équipe dans son propre dépôt, appelé par tag (`ref=v0.1.1`) | Module local, ou code recopié dans chaque environnement | Dev et prod appellent exactement la même version ; une évolution se publie par un nouveau tag, jamais en modifiant un tag existant |
| VPC par le module du registre `terraform-aws-modules/vpc/aws` | VPC écrit à la main | Module maintenu et éprouvé, imposé par le cahier des charges |
| Subnets publics sans NAT Gateway | Subnets privés + NAT Gateway | Une NAT Gateway est facturée à l'heure. Les instances restent injoignables directement : leur SG n'accepte que le SG de l'ALB, sans SSH |
| ALB + ASG (min 2, `health_check_type = "ELB"`) sur 2 zones | Une instance seule | Haute disponibilité : une instance ou une zone qui tombe est remplacée automatiquement, sur la base des health checks de l'ALB |
| Amorçage par `user_data` court (`bootstrap.sh` via `templatefile`) | AMI préconstruite (Packer) | Plus simple et lisible ; le script installe nginx, lit le secret et écrit la page, rien d'autre |
| Secret dans Parameter Store (SecureString), écrit en `value_wo` | Secrets Manager ; secret dans le `user_data` ou une variable classique | Parameter Store standard est gratuit. `value_wo` + variable `ephemeral` gardent la valeur hors du state et du plan. Un secret dans le `user_data` serait lisible par tous ceux qui voient le Launch Template |
| Un rôle IAM d'instance par environnement, limité à `/novasphere/<env>/*` | Un rôle commun, ou `LabInstanceProfile` | Moindre privilège : une instance dev ne peut pas lire le secret de prod |
| State S3 avec verrou natif (`use_lockfile = true`), une clé par environnement | Table DynamoDB pour le verrou | Le verrou natif S3 suffit ; l'ancienne méthode DynamoDB est dépréciée et coûte une ressource de plus |
| Bucket de state créé à la CLI (`scripts/creer-backend.sh`) | Bucket créé par Terraform | Évite le problème de l'œuf et de la poule : le backend doit exister avant le premier `init` |
| CI authentifiée par OIDC (rôle `novasphere-ci`) | Clés d'accès AWS dans les secrets GitHub | Aucune clé longue durée à voler ou à faire tourner ; identifiants temporaires émis à chaque run |
| Rôle CI dans un dossier `bootstrap/` avec son propre state | Rôle CI dans `envs/dev` | Un `destroy` d'environnement ne coupe pas l'accès de la CI |
| Administration par Session Manager | SSH avec paire de clés | Aucun port ouvert, aucune clé à gérer, accès tracé par IAM |
| IMDSv2 obligatoire (`http_tokens = "required"`, hop limit 1) | IMDSv1 | Protège les identifiants du rôle contre le vol par une requête SSRF |

## Extension choisie

**Administration sans SSH.**

- **Ce qu'elle apporte** : on administre les instances sans port 22, sans paire de clés et sans bastion. L'accès passe par IAM (qui a le droit `ssm:SendCommand`) et chaque commande est tracée dans SSM (historique des commandes).
- **Mise en œuvre** : `scripts/admin-ssm.sh dev|prod` envoie le document AWS `AWS-RunShellScript` à toutes les instances portant le tag `Name = novasphere-<env>-web`. Il redémarre nginx, vérifie que le service est actif et que la page répond en local, et contrôle avec `stat` que le fichier du secret est présent (droits, propriétaire), **sans jamais lire sa valeur**. Le script attend la fin de l'exécution et affiche le résultat instance par instance.
- **Prérequis déjà en place dans le socle** : agent SSM préinstallé sur Amazon Linux 2023, politique `AmazonSSMManagedInstanceCore` sur le rôle des instances, sortie 443 vers les points de terminaison SSM. Aucune ressource `aws_key_pair` ni `key_name` dans le code.
- **Démonstration** : lancer `scripts/admin-ssm.sh dev`. Chaque instance affiche `Success`, `nginx : active`, `page locale : HTTP 200` et `secret present : /etc/novasphere/secret (droits 600, proprietaire root)`.
- **Alternative écartée** : SSH avec une paire de clés et le port 22 ouvert. C'est une clé à stocker et à faire tourner, et une surface d'attaque exposée à Internet.

## Ce qui est hors périmètre

Voir [CADRAGE.md](CADRAGE.md), section « Ce que l'équipe écarte ». Les pistes d'amélioration de sécurité (HTTPS, WAF, logs ALB, clé KMS dédiée) sont détaillées dans [SECURITE.md](SECURITE.md).
