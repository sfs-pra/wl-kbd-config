using GLib;

public class FlagUtils : Object {
    /* Both come from wl-kbd-assets */
    private const string LAYOUTS_CFG = "/usr/share/wl-kbd-assets/xkeyboardconfig/layouts.cfg";
    private const string FLAGS_DIR = "/usr/share/wl-kbd-assets/flags";

    public static string build_layouts_config_path () {
        return LAYOUTS_CFG;
    }

    public static string build_flag_dir_path () {
        return FLAGS_DIR;
    }

    public static string get_layout_base_code (string code) {
        string base_code = code.down ().strip ();

        int variant_pos = base_code.index_of ("(");
        if (variant_pos > 0) {
            base_code = base_code.substring (0, variant_pos);
        }

        int slash_pos = base_code.index_of ("/");
        if (slash_pos > 0) {
            base_code = base_code.substring (0, slash_pos);
        }

        return base_code.strip ();
    }

    public static string get_layout_icon_code (string layout_code) {
        string base_code = get_layout_base_code (layout_code);
        if (base_code == "") {
            return "us";
        }

        switch (base_code) {
        case "en":
        case "english":
        case "american":
            return "us";
        case "russian":
            return "ru";
        case "ukrainian":
            return "ua";
        case "belarusian":
            return "by";
        case "ara":
        case "arabic":
            return "ar";
        case "armenian":
            return "am";
        case "bengali":
        case "bangla":
            return "bd";
        case "brazilian":
        case "brazil":
            return "br";
        case "bulgarian":
            return "bg";
        case "canadian":
            return "ca";
        case "croatian":
            return "hr";
        case "czech":
            return "cz";
        case "danish":
            return "dk";
        /* "ee": et.svg (flag-icons) is Ethiopia, Estonia has no flag in wl-kbd-assets */
        case "estonian":
            return "ee";
        case "persian":
            return "ir";
        case "greek":
            return "gr";
        case "hebrew":
            return "il";
        case "hindi":
            return "in";
        case "japanese":
            return "jp";
        case "korean":
            return "kr";
        case "latam":
        case "latinamerican":
            return "es";
        case "polish":
            return "pl";
        case "romanian":
            return "ro";
        case "serbian":
            return "rs";
        case "slovak":
            return "sk";
        case "slovenian":
            return "si";
        case "swedish":
            return "se";
        case "thai":
            return "th";
        case "turkish":
            return "tr";
        case "jp":
        case "nec-vndr":
        case "nec_vndr":
        case "nec_vndr/jp":
            return "jp";
        default:
            return sanitize_icon_token (base_code);
        }
    }

    public static string sanitize_icon_token (string value) {
        if (value == "") {
            return "";
        }

        var builder = new StringBuilder ();
        bool previous_dash = false;

        for (int i = 0; i < value.length; i++) {
            char c = value[i];

            if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
                builder.append_c (c);
                previous_dash = false;
                continue;
            }

            bool separator = c == '/' || c == ' ' || c == '(' || c == ')' ||
                c == '-' || c == '_' || c == '.' || c == ',';
            if (separator && !previous_dash && builder.len > 0) {
                builder.append_c ('-');
                previous_dash = true;
            }
        }

        string result = builder.str;
        while (result.has_suffix ("-")) {
            result = result.substring (0, result.length - 1);
        }

        return result;
    }
}
