using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using AssetsTools.NET;
using AssetsTools.NET.Extra;

internal static class LanguagePatcher
{
    // Match one entry at a time, leaving comments, separators and line endings intact.
    private static readonly Regex Entry = new Regex(
        @"(?:\A|(?<=[\r\n]))[\uFEFF \t]*""(?<key>(?:\\[^\r\n]|[^""\\\r\n])*)""[ \t]*=[ \t]*""(?<value>(?:\\[^\r\n]|[^""\\\r\n])*)""(?=[ \t]*(?:;|[\r\n]|\z))",
        RegexOptions.Compiled);

    private static Dictionary<string, string> ReadExport(string name)
    {
        var entries = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        using (var reader = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(name)))
        {
            foreach (Match row in Entry.Matches(reader.ReadToEnd()))
            {
                string key = row.Groups["key"].Value.TrimEnd(' ');
                // The game's parser uses the first occurrence of each key.
                if (!entries.ContainsKey(key))
                    entries.Add(key, row.Groups["value"].Value);
            }
        }
        return entries;
    }

    private static AssetFileInfo FindMainTable(AssetsManager manager, AssetsFileInstance file, string slot)
    {
        AssetFileInfo result = null;
        foreach (var info in file.file.GetAssetsOfType(AssetClassID.TextAsset))
        {
            var field = manager.GetBaseField(file, info);
            if (field["m_Name"].AsString != slot)
                continue;
            // Scenario overrides also have names like "en". Only the main table has these UI keys.
            string text = field["m_Script"].AsString;
            if (!text.Contains("\"FE_Options_Accessibility_Language\"") ||
                !text.Contains("\"FE_Options_Accessibility_Font_Mode\""))
                continue;
            if (result != null)
                throw new InvalidDataException("Soubor obsahuje více odpovídajících jazykových tabulek.");
            result = info;
        }
        if (result == null)
            throw new InvalidDataException("Hlavní jazyková tabulka nebyla nalezena.");
        return result;
    }

    private static string Translate(string text, string slot)
    {
        var original = ReadExport("en");
        var czech = ReadExport("cs");
        if (slot == "pl")
            czech["FE_Options_Accessibility_English"] = "Angličtina";
        int changed = 0, alreadyTranslated = 0, preserved = 0;
        string result = Entry.Replace(text, delegate(Match row)
        {
            string key = row.Groups["key"].Value.TrimEnd(' ');
            string source, translation;
            var value = row.Groups["value"];
            if (!original.TryGetValue(key, out source) || !czech.TryGetValue(key, out translation))
                preserved++;
            else if (value.Value == translation)
                alreadyTranslated++;
            else if (value.Value == source)
            {
                changed++;
                int offset = value.Index - row.Index;
                return row.Value.Substring(0, offset) + translation + row.Value.Substring(offset + value.Length);
            }
            else
                preserved++;
            return row.Value;
        });
        if (changed + alreadyTranslated == 0)
            throw new InvalidDataException("Tabulka neobsahuje žádný rozpoznaný text.");
        Console.WriteLine("Změněno: {0}, shodných: {1}, ponecháno: {2}.", changed, alreadyTranslated, preserved);
        return result;
    }

    private static IEnumerable<AssetFileInfo> FindComponents(AssetsManager manager, AssetsFileInstance file, string className)
    {
        var metadata = file.file.Metadata;
        for (int i = 0; i < metadata.ScriptTypes.Count; i++)
        {
            var script = metadata.ScriptTypes[i];
            var external = manager.GetExtAsset(file, script.FileId, script.PathId);
            if (external.baseField == null || external.baseField["m_ClassName"].AsString != className)
                continue;
            foreach (var component in file.file.GetAssetsOfType(AssetClassID.MonoBehaviour))
            {
                if (metadata.TypeTreeTypes[component.TypeIdOrIndex].ScriptTypeIndex == i)
                    yield return component;
            }
        }
    }

    // Scenario overrides share the names "en" and "pl". The resource index maps
    // each TextAsset to its scenario even when Unity renumbers the objects.
    private static Dictionary<string, long> ReadResourceIndex(AssetsManager manager, string data, string assetName)
    {
        var scene = manager.LoadAssetsFile(Path.Combine(data, "level0"), false);
        var names = new Dictionary<string, long>(StringComparer.OrdinalIgnoreCase);
        foreach (var component in FindComponents(manager, scene, "EncodedResources"))
        {
            var entries = manager.GetBaseField(scene, component)["resources"]["Array"];
            foreach (var entry in entries.Children)
            {
                var pointer = entry["asset"];
                int fileId = pointer["m_FileID"].AsInt;
                if (fileId > 0 && string.Equals(scene.file.Metadata.Externals[fileId - 1].PathName, assetName, StringComparison.OrdinalIgnoreCase))
                    names.Add(entry["name"].AsString, pointer["m_PathID"].AsLong);
            }
        }
        if (names.Count == 0)
            throw new InvalidDataException("Nepodařilo se načíst seznam textů hry.");
        return names;
    }

    private static void StageText(AssetsManager manager, AssetsFileInstance file, long id, string text,
        Dictionary<long, string> changed, List<AssetsReplacer> replacements)
    {
        var info = file.file.GetAssetInfo(id);
        if (info.TypeId != (int)AssetClassID.TextAsset)
            throw new InvalidDataException("Hra odkazuje na neplatný textový soubor.");
        var field = manager.GetBaseField(file, info);
        if (field["m_Script"].AsString == text)
            return;
        field["m_Script"].AsString = text;
        changed.Add(id, text);
        replacements.Add(new AssetsReplacerFromMemory(file.file, info, field));
    }

    private static string MenuEntry(string slot)
    {
        return "\n// Plague Inc. CZ - language menu\n\"" + (slot == "en" ? "English" : "Polski") + "\" = \"Čeština\";\n";
    }

    private static string WithoutMenuEntry(string text)
    {
        foreach (string slot in new[] { "en", "pl" })
        {
            string suffix = MenuEntry(slot);
            if (text.EndsWith(suffix, StringComparison.Ordinal))
                return text.Substring(0, text.Length - suffix.Length);
        }
        return text;
    }

    private static HashSet<long> StageLanguageMenus(AssetsManager manager, AssetsFileInstance file, List<AssetsReplacer> replacements)
    {
        var menus = new HashSet<long>();
        foreach (var options in FindComponents(manager, file, "CMainOptionsSubScreen"))
        {
            var pointer = manager.GetBaseField(file, options)["accessLanguageDropdown"];
            if (pointer.IsDummy || pointer["m_FileID"].AsInt != 0 || pointer["m_PathID"].AsLong == 0)
                return new HashSet<long>();
            menus.Add(pointer["m_PathID"].AsLong);
        }
        var staged = new List<AssetsReplacer>();
        foreach (long id in menus)
        {
            var info = file.file.GetAssetInfo(id);
            var menu = manager.GetBaseField(file, info);
            var flag = menu["autoTranslate"];
            if (flag.IsDummy || menu["titleLabelTranslate"]["m_PathID"].AsLong == 0)
                return new HashSet<long>();
            if (!flag.AsBool)
            {
                flag.AsBool = true;
                staged.Add(new AssetsReplacerFromMemory(file.file, info, menu));
            }
        }
        replacements.AddRange(staged);
        return menus;
    }

    private static bool Patch(string path, string slot)
    {
        if (Process.GetProcessesByName("PlagueIncEvolved").Length != 0)
            throw new IOException("Před instalací ukončete hru.");
        string temp = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        var manager = new AssetsManager();
        try
        {
            manager.LoadClassPackage(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "classdata.tpk"));
            var file = manager.LoadAssetsFile(path, false);
            var database = manager.LoadClassDatabaseFromPackage(file.file.Metadata.UnityVersion);
            var english = FindMainTable(manager, file, "en");
            var table = slot == "en" ? english : FindMainTable(manager, file, slot);
            string source = WithoutMenuEntry(manager.GetBaseField(file, english)["m_Script"].AsString);
            var replacements = new List<AssetsReplacer>();
            var changed = new Dictionary<long, string>();
            string data = Path.GetDirectoryName(Path.GetFullPath(path));
            var menus = new HashSet<long>();
            if (File.Exists(Path.Combine(data, "Managed", "Assembly-CSharp.dll")) &&
                File.Exists(Path.Combine(data, "globalgamemanagers.assets")))
            {
                manager.MonoTempGenerator = new MonoCecilTempGenerator(Path.Combine(data, "Managed"));
                menus = StageLanguageMenus(manager, file, replacements);
            }
            string translated = Translate(source, slot);
            // The UI looks up the displayed name, then falls back to the English
            // table in every language. The dropdown still saves its original value.
            string alias = menus.Count == 0 ? "" : MenuEntry(slot);
            if (slot == "pl")
                StageText(manager, file, english.PathId, source + alias, changed, replacements);
            StageText(manager, file, table.PathId, slot == "en" ? translated + alias : translated, changed, replacements);
            if (slot == "pl" && File.Exists(Path.Combine(data, "level0")))
            {
                var index = ReadResourceIndex(manager, data, Path.GetFileName(path));
                var polishName = new Regex(@"(?<=[/_])pl(?=(?:_pc)?\.txt$)", RegexOptions.IgnoreCase);
                foreach (var resource in index)
                {
                    if (resource.Value == table.PathId || !polishName.IsMatch(resource.Key))
                        continue;
                    string englishName = polishName.Replace(resource.Key, "en");
                    long englishId;
                    // An override without an English counterpart inherits the main table.
                    string fallback = index.TryGetValue(englishName, out englishId)
                        ? manager.GetBaseField(file, englishId)["m_Script"].AsString : "";
                    StageText(manager, file, resource.Value, fallback, changed, replacements);
                }
            }
            if (replacements.Count == 0)
                return menus.Count > 0;

            using (var writer = new AssetsFileWriter(File.Open(temp, FileMode.CreateNew, FileAccess.Write, FileShare.None)))
                file.file.Write(writer, 0, replacements, database);

            var check = manager.LoadAssetsFile(temp, false);
            if (menus.Any(id => !manager.GetBaseField(check, id)["autoTranslate"].AsBool) ||
                changed.Any(item => manager.GetBaseField(check, item.Key)["m_Script"].AsString != item.Value) ||
                check.file.Metadata.AssetInfos.Count != file.file.Metadata.AssetInfos.Count)
                throw new InvalidDataException("Kontrola upraveného souboru se nezdařila.");
            manager.UnloadAll();
            File.Replace(temp, path, null);
            return menus.Count > 0;
        }
        finally
        {
            manager.UnloadAll();
            if (File.Exists(temp))
                File.Delete(temp);
        }
    }

    private static int Main(string[] args)
    {
        Console.OutputEncoding = new UTF8Encoding(false);
        try
        {
            if (args.Length != 2 || (args[1] != "en" && args[1] != "pl"))
                throw new ArgumentException("Očekává se cesta k souboru a volba en nebo pl.");
            return Patch(args[0], args[1]) ? 0 : 2;
        }
        catch (Exception e)
        {
            Console.Error.WriteLine(e.Message);
            return 1;
        }
    }
}
