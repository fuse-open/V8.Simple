using System;
using System.Linq;
using System.Reflection;
using NUnit.Framework;

var fixture = new V8SimpleTests();
var tests = typeof(V8SimpleTests)
    .GetMethods()
    .Where(method => method.GetCustomAttribute<TestAttribute>() != null)
    .OrderBy(method => method.Name);

foreach (var test in tests)
{
    try
    {
        test.Invoke(fixture, null);
        Console.WriteLine($"PASS {test.Name}");
    }
    catch (TargetInvocationException error)
    {
        Console.Error.WriteLine($"FAIL {test.Name}: {error.InnerException}");
        Environment.ExitCode = 1;
    }
}
