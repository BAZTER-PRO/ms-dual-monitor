using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text;

namespace PersistentWindows.SystrayShell
{
    /// <summary>Starts a new copy of the program that takes over after this one has exited.</summary>
    public static class Relaunch
    {
        /// <summary>The new copy does not check the taskbar again, or it could restart forever.</summary>
        public const string SkipTaskbarCheck = "-wait_taskbar";
        public const string WaitForExit = "-wait_exit";

        private const int MaximumWaitMs = 30000;

        public static string Arguments(IEnumerable<string> current, int processId)
        {
            var result = new StringBuilder(string.Join(" ", SkipTaskbarCheck, WaitForExit, processId));
            bool skipNext = false;
            foreach (string arg in current)
            {
                if (skipNext || arg == WaitForExit || arg == SkipTaskbarCheck)
                {
                    skipNext = arg == WaitForExit;
                    continue;
                }

                result.Append(' ').Append(Quote(arg));
            }

            return result.ToString();
        }

        /// <summary>The previous copy still holds the lock file and may be saving the window history.</summary>
        public static void WaitForPrevious(int processId)
        {
            try
            {
                using (Process previous = Process.GetProcessById(processId))
                    previous.WaitForExit(MaximumWaitMs);
            }
            catch (ArgumentException)
            {
                // Already gone.
            }
        }

        /// <summary>Backslashes are special only in front of a quote (rules of CommandLineToArgvW).</summary>
        public static string Quote(string arg)
        {
            if (arg.Length > 0 && arg.IndexOfAny(new[] { ' ', '\t', '"' }) < 0)
                return arg;

            var result = new StringBuilder("\"");
            int backslashes = 0;
            foreach (char c in arg)
            {
                if (c == '\\')
                {
                    backslashes++;
                    continue;
                }

                result.Append('\\', c == '"' ? backslashes * 2 + 1 : backslashes).Append(c);
                backslashes = 0;
            }

            return result.Append('\\', backslashes * 2).Append('"').ToString();
        }
    }
}
