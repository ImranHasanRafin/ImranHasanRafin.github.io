# Makes the QR code for the contact links page. No internet or extra software needed.
# Run in this folder: powershell -ExecutionPolicy Bypass -File make-qr.ps1
# Writes ..\images\qr-links.svg (website) and qr-links.png (printing), then reads the PNG back to check it.
param([string]$Text = 'https://imranhasanrafin.github.io/links/')

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Text;
// QR version 3 (29 x 29), error correction M: up to 42 bytes, 44 data + 26 correction codewords in one block
public static class Qr {
  public const int N = 29; const int Data = 44, Ecc = 26;
  static int[] exp = new int[512], log = new int[256];
  static Qr() { int x = 1; for (int i = 0; i < 255; i++) { exp[i] = x; log[x] = i; x <<= 1; if (x > 255) x ^= 0x11D; } for (int i = 255; i < 512; i++) exp[i] = exp[i - 255]; }
  static int Mul(int a, int b) { return a == 0 || b == 0 ? 0 : exp[log[a] + log[b]]; }

  public static int[] Correction(int[] data, int count) {
    int[] gen = { 1 };
    for (int i = 0; i < count; i++) { var g = new int[gen.Length + 1]; for (int j = 0; j < gen.Length; j++) { g[j] ^= gen[j]; g[j + 1] ^= Mul(gen[j], exp[i]); } gen = g; }
    var r = new int[data.Length + count]; Array.Copy(data, r, data.Length);
    for (int i = 0; i < data.Length; i++) { int f = r[i]; if (f != 0) for (int j = 0; j < gen.Length; j++) r[i + j] ^= Mul(gen[j], f); }
    var e = new int[count]; Array.Copy(r, data.Length, e, 0, count); return e;
  }
  static bool Masked(int m, int x, int y) {
    switch (m) { case 0: return (x + y) % 2 == 0; case 1: return y % 2 == 0; case 2: return x % 3 == 0; case 3: return (x + y) % 3 == 0;
      case 4: return (x / 3 + y / 2) % 2 == 0; case 5: return x * y % 2 + x * y % 3 == 0; case 6: return (x * y % 2 + x * y % 3) % 2 == 0; default: return ((x + y) % 2 + x * y % 3) % 2 == 0; }
  }
  static bool Reserved(int x, int y) {
    return (x < 9 && y < 9) || (x >= N - 8 && y < 9) || (x < 9 && y >= N - 8) || x == 6 || y == 6 || (x >= 20 && x <= 24 && y >= 20 && y <= 24);
  }
  public static int Format(int mask) { int r = mask; for (int i = 0; i < 10; i++) r = (r << 1) ^ ((r >> 9) * 0x537); return (mask << 10 | r) ^ 0x5412; }
  static IEnumerable<Point> Path() {
    for (int right = N - 1; right >= 1; right -= 2) { if (right == 6) right = 5;
      for (int v = 0; v < N; v++) for (int j = 0; j < 2; j++) { int x = right - j; bool up = ((right + 1) & 2) == 0; int y = up ? N - 1 - v : v; if (!Reserved(x, y)) yield return new Point(x, y); } }
  }
  static void Finder(bool[,] q, int cx, int cy) {
    for (int dy = -4; dy <= 4; dy++) for (int dx = -4; dx <= 4; dx++) { int x = cx + dx, y = cy + dy; if (x < 0 || y < 0 || x >= N || y >= N) continue; int d = Math.Max(Math.Abs(dx), Math.Abs(dy)); q[x, y] = d != 2 && d != 4; }
  }
  static bool[,] Draw(int[] code, int mask) {
    var q = new bool[N, N];
    for (int i = 0; i < N; i++) { q[6, i] = i % 2 == 0; q[i, 6] = i % 2 == 0; }
    Finder(q, 3, 3); Finder(q, N - 4, 3); Finder(q, 3, N - 4);
    for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++) q[22 + dx, 22 + dy] = Math.Max(Math.Abs(dx), Math.Abs(dy)) != 1;
    int k = 0;
    foreach (var p in Path()) { bool b = k < code.Length * 8 && ((code[k >> 3] >> (7 - (k & 7))) & 1) == 1; k++; q[p.X, p.Y] = b ^ Masked(mask, p.X, p.Y); }
    int f = Format(mask); Func<int, bool> bit = i => ((f >> i) & 1) == 1;
    for (int i = 0; i < 6; i++) q[8, i] = bit(i);
    q[8, 7] = bit(6); q[8, 8] = bit(7); q[7, 8] = bit(8);
    for (int i = 9; i < 15; i++) q[14 - i, 8] = bit(i);
    for (int i = 0; i < 8; i++) q[N - 1 - i, 8] = bit(i);
    for (int i = 8; i < 15; i++) q[8, N - 15 + i] = bit(i);
    q[8, N - 8] = true; return q;
  }
  static int Penalty(bool[,] q) {
    int s = 0, dark = 0;
    for (int t = 0; t < 2; t++) for (int a = 0; a < N; a++) {
      var line = new StringBuilder(); for (int b = 0; b < N; b++) line.Append((t == 0 ? q[b, a] : q[a, b]) ? '1' : '0');
      string l = line.ToString(); int run = 1;
      for (int b = 1; b <= N; b++) { if (b < N && l[b] == l[b - 1]) run++; else { if (run >= 5) s += run - 2; run = 1; } }
      foreach (string p in new[] { "10111010000", "00001011101" }) for (int at = l.IndexOf(p, StringComparison.Ordinal); at >= 0; at = l.IndexOf(p, at + 1, StringComparison.Ordinal)) s += 40;
    }
    for (int x = 0; x < N; x++) for (int y = 0; y < N; y++) { if (q[x, y]) dark++; if (x < N - 1 && y < N - 1 && q[x, y] == q[x + 1, y] && q[x, y] == q[x, y + 1] && q[x, y] == q[x + 1, y + 1]) s += 3; }
    return s + (int)(Math.Abs(dark * 100.0 / (N * N) - 50) / 5) * 10;
  }
  public static bool[,] Make(string text) {
    byte[] b = Encoding.UTF8.GetBytes(text); if (b.Length > 42) throw new Exception("Text is too long: 42 characters at most.");
    var bits = new StringBuilder("0100" + Convert.ToString(b.Length, 2).PadLeft(8, '0')); foreach (byte v in b) bits.Append(Convert.ToString(v, 2).PadLeft(8, '0'));
    bits.Append('0', Math.Min(4, Data * 8 - bits.Length)); while (bits.Length % 8 != 0) bits.Append('0');
    var data = new int[Data]; int n = bits.Length / 8; for (int i = 0; i < Data; i++) data[i] = i < n ? Convert.ToInt32(bits.ToString(i * 8, 8), 2) : ((i - n) % 2 == 0 ? 236 : 17);
    var code = new int[Data + Ecc]; data.CopyTo(code, 0); Correction(data, Ecc).CopyTo(code, Data);
    bool[,] best = null; int low = int.MaxValue; for (int m = 0; m < 8; m++) { var q = Draw(code, m); int p = Penalty(q); if (p < low) { low = p; best = q; } } return best;
  }
  // Reads a picture of the code (with its 4-module white border filling the picture)
  public static string Read(Bitmap pic) {
    double k = pic.Width / (double)(N + 8); var q = new bool[N, N];
    for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) q[x, y] = pic.GetPixel((int)((x + 4.5) * k), (int)((y + 4.5) * k)).GetBrightness() < 0.5;
    int f = 0; for (int i = 0; i < 8; i++) if (q[N - 1 - i, 8]) f |= 1 << i; for (int i = 8; i < 15; i++) if (q[8, N - 15 + i]) f |= 1 << i;
    int mask = -1; for (int m = 0; m < 8; m++) if (Format(m) == f) mask = m; if (mask < 0) throw new Exception("Unreadable format");
    var code = new int[Data + Ecc]; int c = 0; foreach (var p in Path()) { if (c < code.Length * 8 && (q[p.X, p.Y] ^ Masked(mask, p.X, p.Y))) code[c >> 3] |= 1 << (7 - (c & 7)); c++; }
    for (int i = 0; i < Ecc; i++) { int s = 0; foreach (int v in code) s = Mul(s, exp[i]) ^ v; if (s != 0) throw new Exception("Damaged code"); }
    if (code[0] >> 4 != 4) throw new Exception("Not text"); int len = (code[0] & 15) << 4 | code[1] >> 4; var o = new byte[len];
    for (int i = 0; i < len; i++) o[i] = (byte)((code[i + 1] & 15) << 4 | code[i + 2] >> 4); return Encoding.UTF8.GetString(o);
  }
}
'@

# Check the maths against the published examples in the QR standard
$sample = [Qr]::Correction([int[]](32,91,11,120,209,114,220,77,67,64,236,17,236,17,236,17), 10) -join ' '
if ($sample -ne '196 35 39 119 235 215 231 226 93 23') { throw "Correction codes are wrong: $sample" }
$formats = '101010000010010','101000100100101','101111001111100','101101101001011','100010111111001','100000011001110','100111110010111','100101010100000'
0..7 | ForEach-Object { if ([Convert]::ToString([Qr]::Format($_), 2) -ne $formats[$_]) { throw "Format code $_ is wrong" } }

$q = [Qr]::Make($Text); $n = [Qr]::N; $s = $n + 8; $k = 40
$path = New-Object Text.StringBuilder
$bmp = New-Object Drawing.Bitmap ($s * $k), ($s * $k); $g = [Drawing.Graphics]::FromImage($bmp); $g.Clear([Drawing.Color]::White)
$ink = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml('#101d37'))
for ($y = 0; $y -lt $n; $y++) { for ($x = 0; $x -lt $n; $x++) { if ($q[$x, $y]) {
  $w = 1; while ($x + $w -lt $n -and $q[($x + $w), $y]) { $w++ }
  [void]$path.Append("M$($x + 4) $($y + 4)h${w}v1h-${w}z"); $g.FillRectangle($ink, ($x + 4) * $k, ($y + 4) * $k, $w * $k, $k); $x += $w } } }
$svg = "<svg xmlns=`"http://www.w3.org/2000/svg`" viewBox=`"0 0 $s $s`" shape-rendering=`"crispEdges`"><path fill=`"#fff`" d=`"M0 0h${s}v${s}H0z`"/><path fill=`"#101d37`" d=`"$path`"/></svg>`n"
[IO.File]::WriteAllText((Join-Path $PSScriptRoot '..\images\qr-links.svg'), $svg, (New-Object Text.UTF8Encoding $false))
$png = Join-Path $PSScriptRoot 'qr-links.png'; $bmp.Save($png, [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()

$back = New-Object Drawing.Bitmap $png; $read = [Qr]::Read($back); $back.Dispose()
if ($read -cne $Text) { throw "The code reads as: $read" }
"QR code made. It reads: $read"
