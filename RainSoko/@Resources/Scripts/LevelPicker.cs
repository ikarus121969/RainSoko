
using System;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

namespace RainSoko
{
    public static class LevelPicker
    {
        // Use the physical desktop coordinates supplied by Rainmeter, including negative
        // coordinates on a monitor to the left or above the primary display.
        [DllImport("user32.dll")]
        private static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        // Retrieve the exact launching skin, not an arbitrary Rainmeter window.
        [StructLayout(LayoutKind.Sequential)]
        private struct CopyData
        {
            public IntPtr Data;
            public int Size;
            public IntPtr Pointer;
        }
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern IntPtr FindWindow(string className, string windowName);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr wParam,
            ref CopyData data, uint flags, uint timeout, out IntPtr result);
        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool SetForegroundWindow(IntPtr window);
        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool IsWindow(IntPtr window);

        private static IntPtr FindSkin(string config)
        {
            if (String.IsNullOrEmpty(config)) return IntPtr.Zero;
            IntPtr tray = FindWindow("RainmeterTrayClass", null);
            if (tray == IntPtr.Zero) return IntPtr.Zero;
            IntPtr buffer = Marshal.StringToHGlobalUni(config);
            try
            {
                CopyData data = new CopyData();
                data.Data = new IntPtr(5101);
                data.Size = checked((config.Length + 1) * 2);
                data.Pointer = buffer;
                IntPtr handle;
                if (SendMessageTimeout(tray, 0x004A, IntPtr.Zero, ref data, 2, 1000, out handle) == IntPtr.Zero)
                    return IntPtr.Zero;
                return handle;
            }
            finally { Marshal.FreeHGlobal(buffer); }
        }

        private sealed class SkinOwner : IWin32Window
        {
            private readonly IntPtr handle;
            public SkinOwner(IntPtr handle) { this.handle = handle; }
            public IntPtr Handle { get { return handle; } }
        }

        private static void RestoreSkinFocus(IntPtr skin)
        {
            if (skin != IntPtr.Zero && IsWindow(skin)) SetForegroundWindow(skin);
        }

        private static void PrepareUI()
        {
            try
            {
                // PER_MONITOR_AWARE_V2, scoped to this STA thread.
                if (SetThreadDpiAwarenessContext(new IntPtr(-4)) == IntPtr.Zero)
                    SetProcessDPIAware();
            }
            catch (EntryPointNotFoundException) { SetProcessDPIAware(); }
            Application.EnableVisualStyles();
        }

        private static Point SkinCenter(int x, int y, int width, int height)
        {
            if (width <= 0 || height <= 0) throw new ArgumentOutOfRangeException("Skin size");
            return new Point(x + width / 2, y + height / 2);
        }

        private static void CenterOnSkin(Form form, Point center)
        {
            Rectangle area = Screen.FromPoint(center).WorkingArea;
            int x = center.X - form.Width / 2;
            int y = center.Y - form.Height / 2;
            x = Math.Max(area.Left, Math.Min(x, area.Right - form.Width));
            y = Math.Max(area.Top, Math.Min(y, area.Bottom - form.Height));
            form.StartPosition = FormStartPosition.Manual;
            form.Location = new Point(x, y);
        }

        public static string RunImport(int x, int y, int width, int height, string config)
        {
            IntPtr skin = FindSkin(config);
            try
            {
                PrepareUI();
                Point center = SkinCenter(x, y, width, height);
                using (Form owner = new Form())
                using (OpenFileDialog dialog = new OpenFileDialog())
                {
                    owner.ShowInTaskbar = false;
                    owner.FormBorderStyle = FormBorderStyle.None;
                    owner.Size = new Size(1, 1);
                    owner.Opacity = 0;
                    owner.TopMost = true;
                    CenterOnSkin(owner, center);
                    if (skin == IntPtr.Zero || !IsWindow(skin)) owner.Show();
                    dialog.Title = "RainSoko - Level file";
                    string bundled = Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "..", "Levels"));
                    if (Directory.Exists(bundled)) dialog.InitialDirectory = bundled;
                    dialog.Filter = "Sokoban-Levels (*.sok;*.xsb;*.txt)|*.sok;*.xsb;*.txt|Alle Dateien (*.*)|*.*";
                    IWin32Window dialogOwner = skin != IntPtr.Zero && IsWindow(skin)
                        ? (IWin32Window)new SkinOwner(skin) : owner;
                    if (dialog.ShowDialog(dialogOwner) != DialogResult.OK) return "CANCEL";

                    if (new FileInfo(dialog.FileName).Length > 8L * 1024 * 1024) return "TOO_LARGE";
                    string text;
                    try { text = File.ReadAllText(dialog.FileName, new UTF8Encoding(false, true)); }
                    catch (DecoderFallbackException) { text = File.ReadAllText(dialog.FileName, Encoding.Default); }
                    return "OK:" + Convert.ToBase64String(Encoding.UTF8.GetBytes(Path.GetFileName(dialog.FileName))) + ":" + Convert.ToBase64String(Encoding.UTF8.GetBytes(text));
                }
            }
            catch (Exception ex) { System.Diagnostics.Trace.WriteLine(ex); return "ERROR"; }
            finally { RestoreSkinFocus(skin); }
        }

    }
}
