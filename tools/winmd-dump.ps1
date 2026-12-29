# Dumps every WinRT interface, delegate, enum and struct in the given .winmd files as text:
# IID, vtable slot (6 = first method after IInspectable, 3 for delegates) and signature.
param([Parameter(Mandatory)][string[]]$Winmd, [Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.Collections.Immutable; using System.IO; using System.Linq; using System.Reflection; using System.Reflection.Metadata; using System.Reflection.PortableExecutable; using System.Text;
public class SigP : ISignatureTypeProvider<string, object> {
  static string N(MetadataReader r, StringHandle ns, StringHandle n) { var a = r.GetString(ns); return a.Length == 0 ? r.GetString(n) : a + "." + r.GetString(n); }
  public string GetPrimitiveType(PrimitiveTypeCode c) { return c.ToString(); }
  public string GetTypeFromDefinition(MetadataReader r, TypeDefinitionHandle h, byte k) { var t = r.GetTypeDefinition(h); return (k == 17 ? "val " : "") + N(r, t.Namespace, t.Name); }
  public string GetTypeFromReference(MetadataReader r, TypeReferenceHandle h, byte k) { var t = r.GetTypeReference(h); return (k == 17 ? "val " : "") + N(r, t.Namespace, t.Name); }
  public string GetTypeFromSpecification(MetadataReader r, object c, TypeSpecificationHandle h, byte k) { return r.GetTypeSpecification(h).DecodeSignature(this, c); }
  public string GetSZArrayType(string e) { return e + "[]"; }
  public string GetArrayType(string e, ArrayShape s) { return e + "[]"; }
  public string GetByReferenceType(string e) { return "out " + e; }
  public string GetPointerType(string e) { return e + "*"; }
  public string GetPinnedType(string e) { return e; }
  public string GetGenericInstantiation(string g, ImmutableArray<string> a) { return g + "<" + string.Join(", ", a) + ">"; }
  public string GetGenericMethodParameter(object c, int i) { return "!!" + i; }
  public string GetGenericTypeParameter(object c, int i) { return "!" + i; }
  public string GetFunctionPointerType(MethodSignature<string> s) { return "fnptr"; }
  public string GetModifiedType(string m, string u, bool q) { return u; }
}
public static class Dump {
  static string AttrName(MetadataReader r, CustomAttribute a) {
    EntityHandle t = a.Constructor.Kind == HandleKind.MemberReference ? r.GetMemberReference((MemberReferenceHandle)a.Constructor).Parent : r.GetMethodDefinition((MethodDefinitionHandle)a.Constructor).GetDeclaringType();
    if (t.Kind == HandleKind.TypeReference) return r.GetString(r.GetTypeReference((TypeReferenceHandle)t).Name);
    if (t.Kind == HandleKind.TypeDefinition) return r.GetString(r.GetTypeDefinition((TypeDefinitionHandle)t).Name);
    return "";
  }
  public static void Run(string file, StringBuilder o) {
    using (var pe = new PEReader(File.OpenRead(file))) {
      var r = pe.GetMetadataReader(); var p = new SigP();
      foreach (var h in r.TypeDefinitions) {
        var t = r.GetTypeDefinition(h); var name = r.GetString(t.Namespace) + "." + r.GetString(t.Name);
        if (name.StartsWith(".")) continue;
        string iid = "", extra = "";
        foreach (var ah in t.GetCustomAttributes()) {
          var a = r.GetCustomAttribute(ah); var an = AttrName(r, a); var b = r.GetBlobReader(a.Value);
          if (an == "GuidAttribute") { b.ReadUInt16(); iid = new Guid(b.ReadUInt32(), b.ReadUInt16(), b.ReadUInt16(), b.ReadByte(), b.ReadByte(), b.ReadByte(), b.ReadByte(), b.ReadByte(), b.ReadByte(), b.ReadByte(), b.ReadByte()).ToString(); }
          else if (an == "StaticAttribute" || an == "ActivatableAttribute" || an == "ComposableAttribute") { b.ReadUInt16(); string s = null; try { s = b.ReadSerializedString(); } catch { } extra += "\n  " + an.Replace("Attribute", "") + " " + ((s != null && s.Contains(".")) ? s : "(default)"); }
        }
        string bt = ""; if (!t.BaseType.IsNil) { if (t.BaseType.Kind == HandleKind.TypeReference) bt = p.GetTypeFromReference(r, (TypeReferenceHandle)t.BaseType, 0); else if (t.BaseType.Kind == HandleKind.TypeDefinition) bt = p.GetTypeFromDefinition(r, (TypeDefinitionHandle)t.BaseType, 0); }
        bool isI = (t.Attributes & TypeAttributes.Interface) != 0;
        if (bt == "System.Enum") { o.Append("enum " + name + "\n"); foreach (var fh in t.GetFields()) { var f = r.GetFieldDefinition(fh); var c = f.GetDefaultValue(); if (c.IsNil) continue; var k = r.GetConstant(c); var br = r.GetBlobReader(k.Value); o.Append("  " + r.GetString(f.Name) + " = " + (k.TypeCode == ConstantTypeCode.UInt32 ? br.ReadUInt32().ToString() : br.ReadInt32().ToString()) + "\n"); } continue; }
        if (bt == "System.ValueType") { o.Append("struct " + name + "\n"); foreach (var fh in t.GetFields()) { var f = r.GetFieldDefinition(fh); o.Append("  " + r.GetString(f.Name) + ": " + f.DecodeSignature(p, null) + "\n"); } continue; }
        bool isD = bt == "System.MulticastDelegate";
        if (isI || isD) {
          o.Append((isD ? "delegate " : "interface ") + name + " " + iid + "\n"); int slot = isD ? 3 : 6;
          foreach (var mh in t.GetMethods()) { var m = r.GetMethodDefinition(mh); var mn = r.GetString(m.Name); if (mn == ".ctor") continue;
            var s = m.DecodeSignature(p, null); var pn = m.GetParameters().Select(x => r.GetParameter(x)).Where(x => x.SequenceNumber > 0).Select(x => r.GetString(x.Name)).ToArray();
            foreach (var ah in m.GetCustomAttributes()) { var a = r.GetCustomAttribute(ah); if (AttrName(r, a) == "OverloadAttribute") { var b = r.GetBlobReader(a.Value); b.ReadUInt16(); mn = b.ReadSerializedString(); } }
            o.Append("  " + slot++ + " " + mn + "(" + string.Join(", ", s.ParameterTypes.Select((x, i) => (i < pn.Length ? pn[i] : "p" + i) + ": " + x)) + ") -> " + s.ReturnType + "\n"); }
          continue; }
        if (bt == "System.Attribute") continue;
        o.Append("class " + name + (bt == "" || bt == "System.Object" ? "" : " : " + bt) + extra + "\n");
        foreach (var ih in t.GetInterfaceImplementations()) { var ii = r.GetInterfaceImplementation(ih); string n = ii.Interface.Kind == HandleKind.TypeReference ? p.GetTypeFromReference(r, (TypeReferenceHandle)ii.Interface, 0) : ii.Interface.Kind == HandleKind.TypeDefinition ? p.GetTypeFromDefinition(r, (TypeDefinitionHandle)ii.Interface, 0) : p.GetTypeFromSpecification(r, null, (TypeSpecificationHandle)ii.Interface, 0);
          bool d = ii.GetCustomAttributes().Any(x => AttrName(r, r.GetCustomAttribute(x)) == "DefaultAttribute"); o.Append("  implements " + n + (d ? " [default]" : "") + "\n"); }
      }
    }
  }
}
'@
$sb = [Text.StringBuilder]::new()
foreach ($w in $Winmd) { [Dump]::Run((Resolve-Path $w).Path, $sb) }
[IO.File]::WriteAllText($Out, $sb.ToString())
