#!/bin/bash
# Inițializare git repo WolfAndRabbit
cd /home/cezar/WolfAndRabbit

git init
git add .
git commit -m "Init: Wolf&Rabbit SNN project — Python skeleton + structură (15 martie 2026)"

# Copiază diagrama din Documents dacă există
if [ -f /home/cezar/Documents/Lup_iepure.drawio ]; then
    cp /home/cezar/Documents/Lup_iepure.drawio /home/cezar/WolfAndRabbit/diagrams/
    git add diagrams/Lup_iepure.drawio
    git commit -m "Add: diagrama arhitectură Lup_iepure.drawio"
    echo "✅ Diagrama copiată"
fi

echo "✅ Git repo inițializat în /home/cezar/WolfAndRabbit"
echo ""
echo "Pentru a adăuga remote GitHub:"
echo "  git remote add origin https://github.com/USER/WolfAndRabbit.git"
echo "  git push -u origin main"
