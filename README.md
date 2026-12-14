# Plague Inc: Evolved – čeština pro Steam

[![Plague Inc: Evolved na Steamu](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/246620/4c67f0dc09d833b843cf5c3834d95bef246ccd49/header.jpg)](https://store.steampowered.com/app/246620/?l=czech)

První nakažený, první zpráva o epidemii, první závod o lék. S tímhle fanouškovským překladem si zahraješ **Plague Inc: Evolved v češtině**. **Čeština 1.25.1** vychází z **verze hry 1.24.0.9** na Steamu pro Windows.

**[Stáhnout nejnovější češtinu][vydani]**

[Stránka překladu na Lokalizace.net](https://lokalizace.net/localizations/plague-inc-evolved) · [Zdrojové soubory na GitHubu](https://github.com/Rychleji/Plague-Inc-Evolved-Cestina)

## Stav překladu

[![Podíl přeložených textů, textů po korektuře a textů ověřených ve hře](.github/translation-progress.svg)](translation-status.txt)

Každý text počítáme do všech fází, kterými prošel. Text ověřený ve hře se tak započítává do všech tří řádků.

## Jak nainstalovat češtinu

1. Na [stránce nejnovějšího vydání][vydani] najdi sekci **Assets** a stáhni soubor s příponou `.exe`.
2. Ujisti se, že máš hru nainstalovanou přes Steam. Pokud běží, ukonči ji. Spusť stažený instalátor a potvrď žádost Windows o oprávnění správce.
3. Zkontroluj cílovou složku. Instalátor ji zkusí najít i v knihovnách Steamu na dalších discích. Pokud ji nenajde, klikni v knihovně Steamu na hru pravým tlačítkem a vyber **Spravovat → Procházet místní soubory**. V instalátoru vyber složku, která se otevřela a obsahuje podsložku `PlagueIncEvolved_Data`.
4. V instalátoru vyber, který jazyk chceš nahradit češtinou. Předvolená je angličtina. Pokud ji chceš ve hře ponechat, vyber polštinu. Při aktualizaci češtiny vyber stejný jazyk jako při první instalaci. Jestli už máš češtinu místo angličtiny a chceš ji přesunout, nejdřív obnov původní soubory podle návodu níže.
5. Nech zaškrtnuté **Automaticky přepnout hru do češtiny** a spusť hru. Pokud chceš jazyk přepnout později, v nastavení hry vyber **Čeština**.

## Po aktualizaci hry

Po aktualizaci hry znovu spusť instalátor z [nejnovějšího vydání][vydani] a vyber stejný jazyk jako při první instalaci. Steam může upravený soubor při aktualizaci přepsat.

Instalátor načte anglické texty ze souboru `PlagueIncEvolved_Data/sharedassets0.assets` v právě nainstalované hře. Podle klíčů k nim přiřadí české překlady a výsledek zapíše zpět do téhož souboru pro vybraný jazyk. Díky tomu by měl fungovat i s novějšími verzemi hry. Nové texty bez překladu zůstanou v angličtině i při instalaci přes polštinu. Pokud se změní formát herních dat, může být potřeba nová verze instalátoru.

## Jak se vrátit k původnímu jazyku

V knihovně Steamu klikni na hru pravým tlačítkem a otevři **Vlastnosti → Nainstalované soubory → Ověřit integritu souborů hry**. Steam obnoví originál. Jazyk si pak můžeš vybrat v nastavení hry.

## Podklady k překladu a sestavení

Český překlad je v souboru `en-sharedassets0.assets-1857.txt` v kořeni repozitáře. Ve složce `Original lang/1.24.0.9` jsou původní anglické a polské texty pro porovnání. K dispozici je také [starší překladová tabulka](Legacy/Plague%20Inc%20Evolved%20CZ.xlsx).

Na 64bitových Windows s .NET Framework 4.7.2 nebo novějším spusť z kořene repozitáře:

```powershell
.\PlagueIncPatchInstaller\Build-Installer.ps1
```

Skript připraví knihovnu AssetsTools.NET z UABEA v8, sestaví nástroj pro úpravu textů a zabalí ho pomocí Inno Setup 6.7.1. Výsledné `.exe` najdeš v `PlagueIncPatchInstaller/Output`. V GitHub Actions můžeš spustit **Sestavení instalátoru** a stáhnout artefakt `cesky-instalator`. Pro sestavení stačí soubory z repozitáře. Herní data se načtou až při instalaci u hráče.

Verzi češtiny určuje soubor [translation-version.txt](translation-version.txt). Zobrazuje se v průvodci instalací, v názvu souboru `.exe` i v jeho vlastnostech. Soubor [game-version.txt](game-version.txt) uvádí verzi hry, ze které překlad vychází.

Po změně překladu v `en-sharedassets0.assets-1857.txt` nebo některého ze souborů s verzí ve větvi `main` sestaví GitHub Actions instalátor a zveřejní ho. Název vydání uvádí verzi češtiny a číslo revize, například `Čeština 1.25.1 r.3`. Tomuto vydání odpovídá Git tag `1.25.1-cz.r3`.

[vydani]: https://github.com/Rychleji/Plague-Inc-Evolved-Cestina/releases/latest
