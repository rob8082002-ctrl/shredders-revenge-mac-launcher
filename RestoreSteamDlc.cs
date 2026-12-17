using System;
using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

public static class RestoreSteamDlc
{
    public static void Main(string[] args)
    {
        using (var assembly = AssemblyDefinition.ReadAssembly(args[0]))
        {
            var type = assembly.MainModule.GetType("Paris.Engine.System.DLC.DLCInfo");
            foreach (var name in new[] { "SetAppID", "IsInstalled", "UpdateState" })
            {
                var method = type.Methods.Single(m => m.Name == name);
                var original = type.Methods.Single(m => m.Name == "orig_" + name);
                Console.WriteLine(name + ": " + string.Join(" | ", original.Body.Instructions.Select(i => i.ToString())));
                method.Body = new MethodBody(method);
                var il = method.Body.GetILProcessor();
                il.Emit(OpCodes.Ldarg_0);
                foreach (var parameter in method.Parameters)
                    il.Emit(OpCodes.Ldarg, parameter);
                il.Emit(OpCodes.Call, original);
                il.Emit(OpCodes.Ret);
            }
            assembly.Write(args[1]);
        }
    }
}
