# Sources de données

## Présentation

Le projet utilise cinq sources de données différentes pour étudier les séismes et la situation des populations dans la région d'Al Haouz.

Ces sources contiennent des informations géographiques, sismiques, démographiques et des informations collectées sur le terrain.

## 1. Rapports de terrain

- **Format :** CSV
- **Nombre d'enregistrements :** 179
- **Contenu :** douars, ménages, maisons détruites ou endommagées, état des routes, accessibilité et besoins prioritaires.

Ces données permettent de connaître les dégâts et les besoins signalés sur le terrain.

## 2. Centres d'hébergement

- **Format :** CSV
- **Nombre d'enregistrements :** 40
- **Contenu :** nom du centre, commune, capacité, personnes hébergées et gestionnaire.

Ces données permettent d'évaluer la situation des centres d'hébergement.

## 3. USGS

- **Format :** GeoJSON
- **Nombre de séismes :** 331
- **Contenu :** magnitude, coordonnées géographiques, date et autres informations sismiques.

Cette source permet d'étudier les événements sismiques.

## 4. GeoNames

- **Format :** TXT
- **Fichier :** `MA.txt`
- **Nombre d'enregistrements bruts :** 153 872
- **Contenu :** noms de lieux, coordonnées géographiques et informations administratives.

Dans l'ODS, seules les localités correspondant aux lieux habités ont été conservées, soit 46 946 enregistrements.

## 5. World Bank

- **Format :** JSON
- **Nombre d'observations :** 66
- **Contenu :** données historiques sur la population rurale du Maroc.

Cette source apporte un contexte démographique au projet.

## Conclusion

L'utilisation de ces cinq sources permet de regrouper plusieurs types d'informations complémentaires dans une même base de données.
