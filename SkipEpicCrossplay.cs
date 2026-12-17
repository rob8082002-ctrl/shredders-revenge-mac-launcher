using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

public static class SkipEpicCrossplay
{
    public static void Main(string[] args)
    {
        using (var assembly = AssemblyDefinition.ReadAssembly(args[0]))
        {
            var epic = assembly.MainModule.GetType("Paris.Engine.EpicHelper");
            foreach (var name in new[] { "Init", "Login", "get_CanLoginToEpic" })
            {
                var method = epic.Methods.Single(m => m.Name == name);
                method.Body = new MethodBody(method);
                var il = method.Body.GetILProcessor();
                if (name == "get_CanLoginToEpic")
                    il.Emit(OpCodes.Ldc_I4_0);
                il.Emit(OpCodes.Ret);
            }
            assembly.Write(args[1]);
        }
    }
}
