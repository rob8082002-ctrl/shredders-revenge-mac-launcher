using System;
using System.IO;
using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

public static class SupportBundledDlc
{
    public static void Main(string[] args)
    {
        using (var assembly = AssemblyDefinition.ReadAssembly(args[0]))
        using (var steam = AssemblyDefinition.ReadAssembly(args[1]))
        {
            var module = assembly.MainModule;
            var dlc = module.GetType("Paris.Engine.System.DLC.DLCInfo");
            var installed = dlc.Methods.Single(m => m.Name == "IsInstalled");
            var original = dlc.Methods.Single(m => m.Name == "orig_IsInstalled");
            var update = dlc.Methods.Single(m => m.Name == "UpdateState");
            var appId = dlc.Methods.Single(m => m.Name == "get_AppID");
            var initialized = module.GetType("Paris.Engine.SteamHelper").Methods.Single(m => m.Name == "get_Initialized");
            var setState = dlc.Methods.Single(m => m.Name == "set_State");
            var unlocked = (int)module.GetType("Paris.Engine.LockState").Fields.Single(f => f.Name == "Unlocked").Constant;
            var appIdValue = module.ImportReference(steam.MainModule.GetType("Steamworks.AppId_t").Fields.Single(f => f.Name == "m_AppId"));
            var subscribed = module.ImportReference(steam.MainModule.GetType("Steamworks.SteamApps").Methods.Single(m => m.Name == "BIsSubscribedApp"));
            var fileExists = module.ImportReference(typeof(File).GetMethod(nameof(File.Exists), new[] { typeof(string) }));
            installed.Body = new MethodBody(installed);
            var il = installed.Body.GetILProcessor();
            var yes = Instruction.Create(OpCodes.Ldc_I4_1);
            var no = Instruction.Create(OpCodes.Ldc_I4_0);

            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, original);
            il.Emit(OpCodes.Brtrue, yes);
            il.Emit(OpCodes.Call, initialized);
            il.Emit(OpCodes.Brfalse, no);
            var shellshock = Instruction.Create(OpCodes.Ldstr, "Content/2d/Animations/BG/Survival/Aftermath/Aftermath.zpbn");
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, appId);
            il.Emit(OpCodes.Call, subscribed);
            il.Emit(OpCodes.Brfalse, no);
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, appId);
            il.Emit(OpCodes.Ldfld, appIdValue);
            il.Emit(OpCodes.Ldc_I4, 2348930);
            il.Emit(OpCodes.Beq, shellshock);
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, appId);
            il.Emit(OpCodes.Ldfld, appIdValue);
            il.Emit(OpCodes.Ldc_I4, 2925190);
            il.Emit(OpCodes.Bne_Un, no);
            foreach (var file in new[] { "Content/Characters/Mondo.zpbn", "Content/Characters/Mona.zpbn" })
            {
                il.Emit(OpCodes.Ldstr, file);
                il.Emit(OpCodes.Call, fileExists);
                il.Emit(OpCodes.Brfalse, no);
            }
            il.Emit(OpCodes.Br, yes);

            il.Append(shellshock);
            il.Emit(OpCodes.Call, fileExists);
            il.Emit(OpCodes.Ret);

            il.Append(yes);
            il.Emit(OpCodes.Ret);
            il.Append(no);
            il.Emit(OpCodes.Ret);

            update.Body = new MethodBody(update);
            il = update.Body.GetILProcessor();
            var done = Instruction.Create(OpCodes.Ret);
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, installed);
            il.Emit(OpCodes.Brfalse, done);
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Ldc_I4, unlocked);
            il.Emit(OpCodes.Call, setState);
            il.Append(done);
            assembly.Write(args[2]);
        }
    }
}
