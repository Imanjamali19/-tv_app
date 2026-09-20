using System.Collections.Concurrent;
using System.Security.Cryptography;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.RegularExpressions;
using System.Text.Json;
using System.Text.Json.Nodes;

// پنل مدیریت محتوای اپ تلویزیون بیمارستان.
// خود db.json منبع اصلی داده است؛ پنل آن را با حفظ ترتیب کلیدها و مقادیر می‌خواند و می‌نویسد.

var baseDir = AppContext.BaseDirectory;
var builder = WebApplication.CreateBuilder(new WebApplicationOptions { Args = args, ContentRootPath = baseDir });
builder.Host.UseWindowsService();
builder.WebHost.ConfigureKestrel(k => k.Limits.MaxRequestBodySize = 64L * 1024 * 1024);
var app = builder.Build();

string Abs(string p) => Path.GetFullPath(p, baseDir);
var cfg = app.Configuration.GetSection("Cms");
var webRoot = Abs(cfg["WebRoot"] ?? "webroot");
var baseUrl = (cfg["BaseUrl"] ?? "http://localhost").TrimEnd('/');
var dataDir = Abs(cfg["DataDir"] ?? "data");
var dbPath = Path.Combine(webRoot, "db.json");
var backupDir = Path.Combine(dataDir, "backups");
var tmpDir = Path.Combine(dataDir, "tmp");
var usersPath = Path.Combine(dataDir, "users.json");
foreach (var d in new[] { webRoot, dataDir, backupDir, tmpDir }) Directory.CreateDirectory(d);

const long MaxUpload = 4L * 1024 * 1024 * 1024;
var sessionTtl = TimeSpan.FromHours(12);
var writeOpts = new JsonSerializerOptions { WriteIndented = true, Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping };
var readOpts = new JsonDocumentOptions { AllowTrailingCommas = true, CommentHandling = JsonCommentHandling.Skip };
var gate = new object();
var sessions = new ConcurrentDictionary<string, (string User, DateTime Exp)>();

var schemaText = File.ReadAllText(Path.Combine(baseDir, "schema.json"));
var schema = JsonNode.Parse(schemaText).AsObject();
var sections = schema["sections"].AsObject();
var settingDefs = schema["settings"].AsArray();
var prayerDefs = schema["prayer"].AsArray();
var uploadDirs = schema["upload_dirs"].AsArray().Select(x => (string)x).ToHashSet();
var uploadKinds = schema["upload_kinds"].AsObject().ToDictionary(
    kv => kv.Key, kv => kv.Value.AsArray().Select(x => (string)x).ToHashSet());
var settingKeys = settingDefs.Select(x => (string)x["key"]).ToHashSet();

// ---------------------------------------------------------------- db.json

JsonObject LoadDb() => File.Exists(dbPath)
    ? JsonNode.Parse(File.ReadAllText(dbPath), null, readOpts) as JsonObject ?? new JsonObject()
    : new JsonObject();

void SaveDb(JsonObject db)
{
    if (File.Exists(dbPath))
    {
        var first = Path.Combine(dataDir, "db.original.json");
        if (!File.Exists(first)) File.Copy(dbPath, first);
        File.Copy(dbPath, Path.Combine(backupDir, $"db-{DateTime.Now:yyyyMMdd-HHmmss-fff}.json"), true);
        foreach (var old in Directory.GetFiles(backupDir, "db-*.json").OrderBy(f => f).SkipLast(30)) File.Delete(old);
    }
    var text = db.ToJsonString(writeOpts);
    var tmp = dbPath + ".tmp";
    File.WriteAllText(tmp, text, new UTF8Encoding(false));
    try { File.Move(tmp, dbPath, true); }
    catch (IOException) { File.WriteAllText(dbPath, text, new UTF8Encoding(false)); File.Delete(tmp); }
}

JsonArray Section(JsonObject db, string key)
{
    if (db[key] is not JsonArray arr) { arr = new JsonArray(); db[key] = arr; }
    return arr;
}

// ---------------------------------------------------------------- auth

string HashPw(string password, string saltHex) =>
    Convert.ToHexString(Rfc2898DeriveBytes.Pbkdf2(password, Convert.FromHexString(saltHex), 200_000, HashAlgorithmName.SHA256, 32));

JsonObject LoadUser() => File.Exists(usersPath) ? JsonNode.Parse(File.ReadAllText(usersPath)).AsObject() : null;

void SaveUser(string user, string password)
{
    var salt = Convert.ToHexString(RandomNumberGenerator.GetBytes(16));
    var obj = new JsonObject { ["username"] = user, ["salt"] = salt, ["hash"] = HashPw(password, salt) };
    File.WriteAllText(usersPath, obj.ToJsonString());
}

bool CheckPw(JsonObject u, string password) =>
    u != null && CryptographicOperations.FixedTimeEquals(
        Encoding.ASCII.GetBytes(HashPw(password, (string)u["salt"])), Encoding.ASCII.GetBytes((string)u["hash"]));

string CurrentUser(HttpContext ctx)
{
    if (ctx.Request.Cookies.TryGetValue("sid", out var t) && sessions.TryGetValue(t, out var s))
    {
        if (s.Exp > DateTime.UtcNow) return s.User;
        sessions.TryRemove(t, out _);
    }
    return null;
}

void StartSession(HttpContext ctx, string user)
{
    foreach (var kv in sessions.Where(kv => kv.Value.Exp < DateTime.UtcNow).ToList()) sessions.TryRemove(kv.Key, out _);
    var token = Convert.ToBase64String(RandomNumberGenerator.GetBytes(32)).Replace('+', '-').Replace('/', '_').TrimEnd('=');
    sessions[token] = (user, DateTime.UtcNow + sessionTtl);
    ctx.Response.Cookies.Append("sid", token, new CookieOptions { HttpOnly = true, SameSite = SameSiteMode.Lax, MaxAge = sessionTtl });
}

IResult Err(int code, string msg) => Results.Json(new { detail = msg }, statusCode: code);
async Task<JsonObject> Body(HttpRequest r) => await JsonNode.ParseAsync(r.Body) as JsonObject ?? new JsonObject();
string Str(JsonNode n) => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : n?.ToString() ?? "";

app.Use(async (ctx, next) =>
{
    var p = ctx.Request.Path.Value ?? "";
    if (p.StartsWith("/api/") && p is not ("/api/me" or "/api/login" or "/api/setup") && CurrentUser(ctx) == null)
    {
        ctx.Response.StatusCode = 401;
        await ctx.Response.WriteAsJsonAsync(new { detail = "ابتدا وارد شوید" });
        return;
    }
    await next();
});

app.MapGet("/api/me", (HttpContext ctx) => Results.Json(new { user = CurrentUser(ctx), needs_setup = LoadUser() == null }));

app.MapPost("/api/setup", async (HttpContext ctx) =>
{
    var b = await Body(ctx.Request);
    var user = Str(b["username"]).Trim(); var pass = Str(b["password"]);
    lock (gate)
    {
        if (LoadUser() != null) return Err(403, "قبلاً تنظیم شده است");
        if (user == "" || pass.Length < 6) return Err(400, "نام کاربری لازم است و رمز حداقل ۶ کاراکتر");
        SaveUser(user, pass);
    }
    StartSession(ctx, user);
    return Results.Json(new { ok = true });
});

app.MapPost("/api/login", async (HttpContext ctx) =>
{
    var b = await Body(ctx.Request);
    var u = LoadUser();
    if (u == null || Str(b["username"]) != (string)u["username"] || !CheckPw(u, Str(b["password"])))
    {
        await Task.Delay(1000);
        return Err(401, "نام کاربری یا رمز اشتباه است");
    }
    StartSession(ctx, (string)u["username"]);
    return Results.Json(new { ok = true });
});

app.MapPost("/api/logout", (HttpContext ctx) =>
{
    if (ctx.Request.Cookies.TryGetValue("sid", out var t)) sessions.TryRemove(t, out _);
    ctx.Response.Cookies.Delete("sid");
    return Results.Json(new { ok = true });
});

app.MapPost("/api/password", async (HttpContext ctx) =>
{
    var b = await Body(ctx.Request);
    var u = LoadUser();
    if (!CheckPw(u, Str(b["old"]))) return Err(400, "رمز فعلی اشتباه است");
    var np = Str(b["new"]);
    if (np.Length < 6) return Err(400, "رمز جدید حداقل ۶ کاراکتر باشد");
    lock (gate) SaveUser((string)u["username"], np);
    return Results.Json(new { ok = true });
});

app.MapGet("/api/schema", () =>
{
    var copy = JsonNode.Parse(schemaText).AsObject();
    copy["base_url"] = baseUrl;
    return Results.Text(copy.ToJsonString(writeOpts), "application/json; charset=utf-8");
});

// ---------------------------------------------------------------- items
// شناسه ردیف (rid) همان ایندکس آیتم در آرایه است؛ چون ممکن است id تکراری یا نداشته باشد.

JsonObject SectionSpec(string s) => sections[s]?.AsObject();

JsonObject CleanItem(JsonObject spec, JsonObject body, JsonObject item)
{
    foreach (var f in spec["fields"].AsArray())
    {
        var key = (string)f["key"];
        if (body.ContainsKey(key)) item[key] = Str(body[key]).Trim();
    }
    return item;
}

app.MapGet("/api/items/{section}", (string section) =>
{
    if (SectionSpec(section) == null) return Err(404, "بخش نامعتبر");
    lock (gate)
    {
        var arr = LoadDb()[section] as JsonArray ?? new JsonArray();
        var res = new JsonArray();
        for (int i = 0; i < arr.Count; i++) res.Add(new JsonObject { ["rid"] = i, ["data"] = arr[i].DeepClone() });
        return Results.Text(res.ToJsonString(writeOpts), "application/json; charset=utf-8");
    }
});

app.MapPost("/api/items/{section}", async (string section, HttpContext ctx) =>
{
    var spec = SectionSpec(section);
    if (spec == null) return Err(404, "بخش نامعتبر");
    var body = await Body(ctx.Request);
    lock (gate)
    {
        var db = LoadDb();
        var arr = Section(db, section);
        var item = new JsonObject();
        if ((bool)spec["has_id"])
        {
            long max = 0;
            foreach (var it in arr)
                if (it is JsonObject o && o["id"] is JsonValue v && v.TryGetValue<long>(out var n) && n > max) max = n;
            item["id"] = max + 1;
        }
        CleanItem(spec, body, item);
        arr.Add(item);
        SaveDb(db);
        return Results.Text(new JsonObject { ["rid"] = arr.Count - 1, ["data"] = item.DeepClone() }.ToJsonString(writeOpts), "application/json; charset=utf-8");
    }
});

app.MapPut("/api/items/{section}/{rid:int}", async (string section, int rid, HttpContext ctx) =>
{
    var spec = SectionSpec(section);
    if (spec == null) return Err(404, "بخش نامعتبر");
    var body = await Body(ctx.Request);
    lock (gate)
    {
        var db = LoadDb();
        var arr = Section(db, section);
        if (rid < 0 || rid >= arr.Count || arr[rid] is not JsonObject item) return Err(404, "آیتم پیدا نشد");
        CleanItem(spec, body, item);
        SaveDb(db);
        return Results.Text(new JsonObject { ["rid"] = rid, ["data"] = item.DeepClone() }.ToJsonString(writeOpts), "application/json; charset=utf-8");
    }
});

app.MapDelete("/api/items/{section}/{rid:int}", (string section, int rid) =>
{
    if (SectionSpec(section) == null) return Err(404, "بخش نامعتبر");
    lock (gate)
    {
        var db = LoadDb();
        var arr = Section(db, section);
        if (rid < 0 || rid >= arr.Count) return Err(404, "آیتم پیدا نشد");
        arr.RemoveAt(rid);
        SaveDb(db);
    }
    return Results.Json(new { ok = true });
});

app.MapPost("/api/items/{section}/reorder", async (string section, HttpContext ctx) =>
{
    if (SectionSpec(section) == null) return Err(404, "بخش نامعتبر");
    var body = await Body(ctx.Request);
    var order = (body["order"] as JsonArray)?.Select(x => (int)x).ToList() ?? new List<int>();
    lock (gate)
    {
        var db = LoadDb();
        var arr = Section(db, section);
        if (order.Count != arr.Count || order.Distinct().Count() != arr.Count || order.Any(i => i < 0 || i >= arr.Count))
            return Err(400, "ترتیب نامعتبر؛ صفحه را تازه کنید");
        var next = new JsonArray();
        foreach (var i in order) next.Add(arr[i].DeepClone());
        db[section] = next;
        SaveDb(db);
    }
    return Results.Json(new { ok = true });
});

// ---------------------------------------------------------------- settings

app.MapGet("/api/settings", () =>
{
    lock (gate)
    {
        var db = LoadDb();
        var res = new JsonObject();
        foreach (var k in settingKeys.Append("prayer_config"))
            if (db[k] != null) res[k] = db[k].DeepClone();
        return Results.Text(res.ToJsonString(writeOpts), "application/json; charset=utf-8");
    }
});

app.MapPut("/api/settings", async (HttpContext ctx) =>
{
    var body = await Body(ctx.Request);
    lock (gate)
    {
        var db = LoadDb();
        foreach (var kv in body)
        {
            if (kv.Key == "prayer_config")
            {
                var cfgObj = db["prayer_config"] as JsonObject ?? new JsonObject();
                var incoming = kv.Value as JsonObject ?? new JsonObject();
                foreach (var f in prayerDefs)
                {
                    var key = (string)f["key"];
                    if (!incoming.ContainsKey(key)) continue;
                    var raw = Str(incoming[key]);
                    if ((string)f["type"] == "number")
                    {
                        if (!double.TryParse(raw, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out var num))
                            return Err(400, $"مقدار «{(string)f["label"]}» عدد نیست");
                        cfgObj[key] = num;
                    }
                    else cfgObj[key] = raw;
                }
                db["prayer_config"] = cfgObj;
            }
            else if (settingKeys.Contains(kv.Key)) db[kv.Key] = Str(kv.Value);
            else return Err(400, $"کلید نامعتبر: {kv.Key}");
        }
        SaveDb(db);
    }
    return Results.Json(new { ok = true });
});

// ---------------------------------------------------------------- upload

app.MapPost("/api/upload", async (HttpContext ctx, string upload_id, int index, int total, string filename, string dir, string kind) =>
{
    if (!uploadDirs.Contains(dir) || !uploadKinds.TryGetValue(kind, out var exts)) return Err(400, "مقصد یا نوع فایل نامعتبر");
    var ext = Path.GetExtension(filename).ToLowerInvariant();
    if (!exts.Contains(ext)) return Err(400, $"پسوند {(ext == "" ? "؟" : ext)} برای این بخش مجاز نیست");
    if (!Regex.IsMatch(upload_id, "^[A-Za-z0-9]{8,64}$") || index < 0 || index >= total) return Err(400, "پارامتر نامعتبر");

    var part = Path.Combine(tmpDir, upload_id + ".part");
    if (index > 0 && !File.Exists(part)) return Err(400, "تکه‌های قبلی پیدا نشد؛ آپلود را دوباره شروع کنید");
    await using (var fs = new FileStream(part, index == 0 ? FileMode.Create : FileMode.Append, FileAccess.Write))
        await ctx.Request.Body.CopyToAsync(fs);
    if (new FileInfo(part).Length > MaxUpload) { File.Delete(part); return Err(413, "حجم فایل بیش از حد مجاز است"); }
    if (index < total - 1) return Results.Json(new { done = false });

    var stem = Regex.Replace(Path.GetFileNameWithoutExtension(filename), "[^A-Za-z0-9._-]+", "_").Trim('.', '_');
    if (stem == "") stem = "file";
    if (stem.Length > 80) stem = stem[..80];
    var destDir = Path.Combine(webRoot, "media", dir == "root" ? "" : dir.Replace('/', Path.DirectorySeparatorChar));
    Directory.CreateDirectory(destDir);
    var name = stem + ext;
    for (int n = 1; File.Exists(Path.Combine(destDir, name)); n++) name = $"{stem}_{n}{ext}";
    File.Move(part, Path.Combine(destDir, name));
    var rel = new[] { "media" }.Concat(dir == "root" ? Array.Empty<string>() : dir.Split('/')).Append(name);
    return Results.Json(new { done = true, url = baseUrl + "/" + string.Join("/", rel.Select(Uri.EscapeDataString)) });
});

app.MapGet("/", () => Results.File(Path.Combine(baseDir, "static", "index.html"), "text/html; charset=utf-8"));

app.Run();
