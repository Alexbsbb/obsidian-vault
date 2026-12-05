----
type: whatsapp-reconnect
name: reconnect-zapsender-alex
version: 1.0.0
instance: ZapSender-Alex
tags:
  - evolution-go
  - whatsapp
  - reconnection
timeout: 60
notify_on_complete: true
----

#!/bin/bash
# Reconectar instância ZapSender-Alex

echo "📱 Reconectando: ZapSender-Alex"
echo "================================="

# 1. Verificar se instância existe
echo "1. Verificando instância..."
curl -s "http://localhost:4000/instance/find?instance=ZapSender-Alex" \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" | head -c 300

# 2. Gerar novo QR Code
echo -e "\n\n2. Gerando novo QR Code..."
curl -X POST "http://localhost:4000/instance/connect/ZapSender-Alex" \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
  -H "Content-Type: application/json" \
  -d '{"instance": "ZapSender-Alex"}'

# 3. Alternativa: Forçar nova geração QR
# Se o connect não funcionar:
# curl -X POST "http://localhost:4000/instance/qrcode/ZapSender-Alex" \
#   -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398"

echo -e "\n\n✅ QR Code gerado!"
echo "📲 Escaneie com seu WhatsApp:"
echo "   1. Abra WhatsApp no celular"
echo "   2. Menu > Configurações > Dispositivos conectados"
echo "   3. Toque em ‘Conectar um dispositivo’"
echo "   4. Escaneie o QR Code que aparecer"