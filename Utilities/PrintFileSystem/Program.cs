using Mono.Unix;
using System.Diagnostics;
using System.Runtime.CompilerServices;
using System.Text;

namespace PrintFileSystem
{
    internal class Program
    {
        static void Main(string[] args)
        {
            StringBuilder sb = new();

            string rootPath = args[0];
            DirectoryInfo rootInfo = new DirectoryInfo(rootPath);

            EnumerateDirectory(rootInfo, sb);

            string fileInfoPath = Path.Combine(rootPath, "FileInfo.txt");
            File.WriteAllText(fileInfoPath, sb.ToString());
        }

        private static void EnumerateDirectory(DirectoryInfo rootPath, StringBuilder output)
        {
            if (rootPath.FullName.StartsWith("/dev") ||
                rootPath.FullName.StartsWith("/proc") ||
                rootPath.FullName.StartsWith("/run") ||
                rootPath.FullName.StartsWith("/tmp") ||
                rootPath.FullName.StartsWith("/var/run") ||
                rootPath.FullName.StartsWith("/sys"))
               
                return;

            foreach (var file in rootPath.GetFiles())
            {
                string attributes = "";
                string isLink = "";
                string outputMd5 = "";

                try
                {
                    if (OperatingSystem.IsLinux())
                    {
                        var fileInfo = new UnixFileInfo(file.FullName);
                        attributes = file.Attributes.ToString();
                        isLink = file.LinkTarget != null ? file.LinkTarget : "";

                        ProcessStartInfo startInfo = new ProcessStartInfo() { FileName = "md5sum", Arguments = file.FullName, RedirectStandardOutput = true };
                        Process proc = new Process() { StartInfo = startInfo, };
                        proc.Start();
                        proc.WaitForExit();
                        outputMd5 = proc.StandardOutput.ReadToEnd();
                    }
                    else
                    {
                        attributes = file.Attributes.ToString();
                        isLink = file.LinkTarget != null ? file.LinkTarget.ToString() : "";
                    }
                }
                catch(Exception ex) { Console.WriteLine(file.FullName); Console.WriteLine(ex.Message); }

                output.AppendLine($"File:{file.FullName} - {file.Length} - {attributes} - {isLink} - {outputMd5}");
            }

            foreach (var dir in rootPath.GetDirectories())
            {
                string attributes = "";
                string isLink = "";

                try
                {
                    if (OperatingSystem.IsLinux())
                    {
                        var fileInfo = new UnixFileInfo(dir.FullName);
                        attributes = dir.Attributes.ToString();
                        isLink = dir.LinkTarget != null ? dir.LinkTarget : "";
                    }
                    else
                    {
                        attributes = dir.Attributes.ToString();
                        isLink = dir.LinkTarget != null ? dir.LinkTarget.ToString() : "";
                    }
                }
                catch (Exception ex) { Console.WriteLine(dir.FullName); Console.WriteLine(ex.Message); }

                output.AppendLine($"Dir:{dir.FullName} - {attributes} -  {isLink}");
                EnumerateDirectory(dir, output);
            }

        }
    }
}
