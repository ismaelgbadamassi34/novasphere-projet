#!/usr/bin/env bash
# Extension « Administration sans SSH » : opération d'administration par SSM Run Command.
#
# Redémarre nginx sur toutes les instances d'un environnement, vérifie que le service
# répond et que le fichier du secret est présent, sans SSH, sans paire de clés et
# sans aucun port ouvert. La valeur du secret n'est jamais lue ni affichée.
#
# Usage : scripts/admin-ssm.sh dev|prod
# Prérequis : AWS CLI configurée sur le compte du projet (référent AWS).
set -euo pipefail

ENV="${1:-}"
case "$ENV" in
  dev | prod) ;;
  *)
    echo "Usage : $0 dev|prod" >&2
    exit 1
    ;;
esac

REGION="${REGION:-eu-west-3}"
TARGET="novasphere-${ENV}-web" # tag Name posé par l'ASG sur chaque instance

# Commandes exécutées en root sur chaque instance par l'agent SSM.
# Les $(...) sont volontairement entre apostrophes : ils s'exécutent sur l'instance, pas ici.
# shellcheck disable=SC2016
PARAMS='{"commands":[
  "systemctl restart nginx",
  "echo \"nginx : $(systemctl is-active nginx)\"",
  "echo \"page locale : HTTP $(curl -s -o /dev/null -w %{http_code} http://localhost/)\"",
  "stat -c \"secret present : %n (droits %a, proprietaire %U)\" /etc/novasphere/secret"
]}'

COMMAND_ID=$(aws ssm send-command \
  --region "$REGION" \
  --document-name "AWS-RunShellScript" \
  --targets "Key=tag:Name,Values=${TARGET}" \
  --comment "NovaSphere ${ENV} : redemarrage nginx sans SSH" \
  --parameters "$PARAMS" \
  --query "Command.CommandId" --output text)

echo "Commande SSM ${COMMAND_ID} envoyée aux instances tag Name=${TARGET} (${REGION})"

# Attendre que toutes les instances aient terminé (au plus 2 min 30).
for _ in $(seq 1 30); do
  sleep 5
  TOTAL=$(aws ssm list-command-invocations --region "$REGION" --command-id "$COMMAND_ID" \
    --query "length(CommandInvocations)" --output text)
  EN_COURS=$(aws ssm list-command-invocations --region "$REGION" --command-id "$COMMAND_ID" \
    --query "length(CommandInvocations[?Status=='Pending' || Status=='InProgress' || Status=='Delayed'])" \
    --output text)
  if [ "$TOTAL" -gt 0 ] && [ "$EN_COURS" -eq 0 ]; then
    break
  fi
done

aws ssm list-command-invocations --region "$REGION" --command-id "$COMMAND_ID" --details \
  --query "CommandInvocations[].{Instance:InstanceId,Statut:Status,Sortie:CommandPlugins[0].Output}" \
  --output table

ECHECS=$(aws ssm list-command-invocations --region "$REGION" --command-id "$COMMAND_ID" \
  --query "length(CommandInvocations[?Status!='Success'])" --output text)
if [ "$TOTAL" -eq 0 ] || [ "$ECHECS" -ne 0 ]; then
  echo "ECHEC : ${ECHECS} instance(s) en erreur sur ${TOTAL}" >&2
  exit 1
fi
echo "OK : ${TOTAL} instance(s) administrée(s) sans SSH"
