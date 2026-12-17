using System;
using System.IO;
using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

public static class FixShutdown
{
    public static void Main(string[] args)
    {
        using (var resolver = new DefaultAssemblyResolver())
        {
            resolver.AddSearchDirectory(Path.GetDirectoryName(Path.GetFullPath(args[0])));
            using (var assembly = AssemblyDefinition.ReadAssembly(args[0], new ReaderParameters { AssemblyResolver = resolver }))
            {
                var game = assembly.MainModule.GetType("Paris.Paris");
                var shutdown = game.Methods.Single(m => m.Name == "Uninit");
                var original = game.Methods.Single(m => m.Name == "orig_Uninit");
                var baseCall = original.Body.Instructions.Single(i => i.OpCode == OpCodes.Call
                    && i.Operand is MethodReference m && m.Name == "Uninit"
                    && m.DeclaringType.FullName == game.BaseType.FullName);
                var calls = shutdown.Body.Instructions.Where(i => i.Operand is MethodReference m
                    && (m.FullName == shutdown.FullName || m.FullName == ((MethodReference)baseCall.Operand).FullName)).ToArray();
                if (calls.Length == 0)
                {
                    var il = shutdown.Body.GetILProcessor();
                    var entry = shutdown.Body.Instructions[0];
                    il.InsertBefore(entry, il.Create(OpCodes.Ldarg_0));
                    il.InsertBefore(entry, il.Create(OpCodes.Call, (MethodReference)baseCall.Operand));
                }
                else
                {
                    var call = calls.Single();
                    call.OpCode = OpCodes.Call;
                    call.Operand = baseCall.Operand;
                }
                assembly.Write(args[1]);
            }
        }
    }
}
