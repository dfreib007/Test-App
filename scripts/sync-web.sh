#!/bin/sh
# Kopiert den Fragenkatalog aus PhysikCore in die Web-App. Nach jeder Änderung am Katalog ausführen.
set -e
cd "$(dirname "$0")/.."
cp PhysikCore/Sources/PhysikCore/Resources/questions.json docs/questions.json
echo "docs/questions.json aktualisiert"
