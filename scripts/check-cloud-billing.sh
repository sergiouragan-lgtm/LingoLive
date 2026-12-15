#!/usr/bin/env bash
set -euo pipefail
project=${1:?Informe o projeto Google Cloud}
# Some deploy identities can push images but cannot read billing information.
if ! enabled=$(gcloud billing projects describe "$project" --quiet --format='value(billingEnabled)'); then
  echo "::warning::Não foi possível consultar a faturação de $project. O envio ao Artifact Registry continuará a validar o acesso."
  exit 0
fi
case "${enabled,,}" in
  true) echo "Faturação ativa em $project." ;;
  false)
    echo "::error title=Faturação desativada no Google Cloud::Associe uma conta de faturação ativa a $project em https://console.cloud.google.com/billing/linkedaccount?project=$project e repita os trabalhos com falha."
    exit 1 ;;
  *) echo "::warning::Estado de faturação desconhecido para $project." ;;
esac
