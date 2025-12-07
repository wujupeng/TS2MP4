using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Windows.Forms;

namespace TS2MP4
{
    public class MainForm : Form
    {
        TextBox txtInput;
        Button btnInput;
        TextBox txtOutput;
        Button btnOutput;
        CheckBox chkFfmpeg;
        Button btnStart;
        TextBox logBox;
        ProgressBar progress;

        public MainForm()
        {
            Text = "TS2MP4 v" + GetVersion();
            Width = 860; Height = 520; MinimumSize = new System.Drawing.Size(620, 420);
            Icon = LoadIcon();
            var lblInput = new Label { Text = "Input Root", Left = 20, Top = 20, Width = 100 };
            txtInput = new TextBox { Left = 130, Top = 18, Width = 360 };
            btnInput = new Button { Text = "Browse", Left = 500, Top = 16, Width = 80 };
            var lblOutput = new Label { Text = "Output Dir", Left = 20, Top = 60, Width = 100 };
            txtOutput = new TextBox { Left = 130, Top = 58, Width = 360, Text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "mv") };
            btnOutput = new Button { Text = "Browse", Left = 500, Top = 56, Width = 80 };
            chkFfmpeg = new CheckBox { Left = 20, Top = 96, Width = 200 };
            btnStart = new Button { Text = "Start", Left = 500, Top = 96, Width = 80 };
            logBox = new TextBox { Left = 20, Top = 140, Width = 560, Height = 280, Multiline = true, ScrollBars = ScrollBars.Vertical };
            progress = new ProgressBar { Left = 20, Top = 350, Width = 560 };

            Controls.AddRange(new Control[] { lblInput, txtInput, btnInput, lblOutput, txtOutput, btnOutput, chkFfmpeg, btnStart, logBox, progress });

            AnchorControl(lblInput, AnchorStyles.Top | AnchorStyles.Left);
            AnchorControl(txtInput, AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right);
            AnchorControl(btnInput, AnchorStyles.Top | AnchorStyles.Right);
            AnchorControl(lblOutput, AnchorStyles.Top | AnchorStyles.Left);
            AnchorControl(txtOutput, AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right);
            AnchorControl(btnOutput, AnchorStyles.Top | AnchorStyles.Right);
            AnchorControl(chkFfmpeg, AnchorStyles.Top | AnchorStyles.Left);
            AnchorControl(btnStart, AnchorStyles.Top | AnchorStyles.Right);
            AnchorControl(logBox, AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right | AnchorStyles.Bottom);
            AnchorControl(progress, AnchorStyles.Left | AnchorStyles.Right | AnchorStyles.Bottom);

            btnInput.Click += (s, e) => { using (var d = new FolderBrowserDialog()) { if (d.ShowDialog() == DialogResult.OK) txtInput.Text = d.SelectedPath; } };
            btnOutput.Click += (s, e) => { using (var d = new FolderBrowserDialog()) { if (d.ShowDialog() == DialogResult.OK) txtOutput.Text = d.SelectedPath; } };

            var ff = FindExe("ffmpeg.exe");
            chkFfmpeg.Text = ff != null ? "Use ffmpeg (detected)" : "Use ffmpeg (not detected)";
            chkFfmpeg.Checked = ff != null;
            chkFfmpeg.Enabled = ff != null;

            btnStart.Click += (s, e) => StartProcess(ff);
        }

        void AnchorControl(Control c, AnchorStyles s) { c.Anchor = s; }

        string GetVersion()
        {
            try { return System.Reflection.Assembly.GetExecutingAssembly().GetName().Version.ToString(); } catch { return "1.0.0"; }
        }

        System.Drawing.Icon LoadIcon()
        {
            try
            {
                var exe = System.Diagnostics.Process.GetCurrentProcess().MainModule.FileName;
                var ico = System.Drawing.Icon.ExtractAssociatedIcon(exe);
                if (ico != null) return ico;
            }
            catch { }
            try
            {
                var icoPath = Path.Combine(AppContext.BaseDirectory, "ts2mp4.ico");
                if (File.Exists(icoPath)) return new System.Drawing.Icon(icoPath);
            }
            catch { }
            return null;
        }

        void StartProcess(string ffmpegPath)
        {
            var root = txtInput.Text;
            var outRoot = txtOutput.Text;
            if (string.IsNullOrWhiteSpace(root) || !Directory.Exists(root)) { MessageBox.Show("Please select a valid input directory"); return; }
            if (!Directory.Exists(outRoot)) Directory.CreateDirectory(outRoot);

            var targets = new System.Collections.Generic.List<string>();
            var tsRoot = Directory.EnumerateFiles(root, "*.ts", SearchOption.TopDirectoryOnly).Select(Path.GetFileNameWithoutExtension).Where(x => int.TryParse(x, out _)).ToList();
            if (tsRoot.Count > 0 && tsRoot.Contains("0")) targets.Add(root);
            foreach (var d in Directory.EnumerateDirectories(root, "*", SearchOption.AllDirectories))
            {
                var tsFiles = Directory.EnumerateFiles(d, "*.ts", SearchOption.TopDirectoryOnly).Select(Path.GetFileNameWithoutExtension).Where(x => int.TryParse(x, out _)).ToList();
                if (tsFiles.Count > 0 && tsFiles.Contains("0")) targets.Add(d);
            }
            if (targets.Count == 0) { logBox.AppendText("No convertible directories found" + Environment.NewLine); return; }
            targets = targets.OrderBy(x => x).ToList();
            progress.Minimum = 0; progress.Maximum = targets.Count; progress.Value = 0;

            var dirIndexMap = new System.Collections.Generic.Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            var nextIndex = 1;
            foreach (var dir in targets)
            {
                logBox.AppendText("Processing: " + dir + Environment.NewLine);
                var nums = Directory.EnumerateFiles(dir, "*.ts", SearchOption.TopDirectoryOnly)
                    .Select(f => Path.GetFileNameWithoutExtension(f))
                    .Select(s => { int v; return int.TryParse(s, out v) ? (int?)v : null; })
                    .Where(v => v.HasValue).Select(v => v.Value).ToList();
                if (nums.Count == 0) { progress.Value += 1; continue; }
                var max = nums.Max();
                var norm = Path.GetFullPath(dir).TrimEnd(Path.DirectorySeparatorChar);
                string outName;
                if (dirIndexMap.ContainsKey(norm)) outName = dirIndexMap[norm].ToString("D3") + ".mp4";
                else { outName = nextIndex.ToString("D3") + ".mp4"; dirIndexMap[norm] = nextIndex; nextIndex++; }
                var outFile = Path.Combine(outRoot, outName);
                if (ffmpegPath != null && chkFfmpeg.Checked)
                {
                    var listPath = Path.Combine(dir, "list.txt");
                    var lines = new System.Collections.Generic.List<string>();
                    for (int i = 0; i <= max; i++)
                    {
                        var p = Path.Combine(dir, i + ".ts");
                        if (File.Exists(p)) lines.Add("file '" + p.Replace("'", "''") + "'");
                    }
                    File.WriteAllLines(listPath, lines, new UTF8Encoding(false));
                    var psi = new ProcessStartInfo(ffmpegPath, "-y -f concat -safe 0 -i \"" + listPath + "\" -c copy \"" + outFile + "\"")
                    { UseShellExecute = false, RedirectStandardError = true, RedirectStandardOutput = true };
                    var p1 = Process.Start(psi); p1.WaitForExit(); var err = p1.StandardError.ReadToEnd(); if (!string.IsNullOrEmpty(err)) logBox.AppendText(err + Environment.NewLine); if (File.Exists(listPath)) File.Delete(listPath);
                }
                else
                {
                    using (var outStream = File.Create(outFile))
                    {
                        for (int i = 0; i <= max; i++)
                        {
                            var fp = Path.Combine(dir, i + ".ts");
                            if (File.Exists(fp))
                            {
                                using (var inStream = File.OpenRead(fp)) { inStream.CopyTo(outStream); }
                                if (i % 50 == 0) logBox.AppendText("  " + i + ".ts" + Environment.NewLine);
                            }
                        }
                    }
                }
                logBox.AppendText("Output: " + outFile + Environment.NewLine);
                progress.Value += 1; Refresh();
            }
            logBox.AppendText("Done" + Environment.NewLine);
        }

        string FindExe(string name)
        {
            try
            {
                var path = Environment.GetEnvironmentVariable("PATH") ?? string.Empty;
                foreach (var dir in path.Split(Path.PathSeparator).Where(p => !string.IsNullOrWhiteSpace(p)))
                {
                    var candidate = Path.Combine(dir.Trim(), name);
                    if (File.Exists(candidate)) return candidate;
                }
            }
            catch { }
            return null;
        }
    }
}
