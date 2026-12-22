// Sube un comprobante de pago al bucket privado "comprobantes-pagos" y lo asocia al pago (pagos."comprobanteArchivo").
// La usa Claude cuando Facundo le manda la foto. Se protege con una clave temporal: en la tabla "clavesSubida"
// se guarda solo su hash SHA-256 con fecha de vencimiento (la tabla no la puede leer nadie desde la app).
// Pedido: { pagoId, contentType, base64, reemplazar? } con el encabezado x-clave.
import { createClient } from "jsr:@supabase/supabase-js@2";

const BUCKET = "comprobantes-pagos";
const TIPOS: Record<string, string> = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp", "image/heic": "heic", "application/pdf": "pdf" };
const json = (o: unknown, status = 200) => new Response(JSON.stringify(o), { status, headers: { "Content-Type": "application/json" } });

async function sha256(t: string) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t));
  return Array.from(new Uint8Array(b)).map(x => x.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Solo POST" }, 405);
  const clave = req.headers.get("x-clave") || "";
  if (clave.length < 32) return json({ error: "Sin clave" }, 401);
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: k } = await db.from("clavesSubida").select("hash").eq("hash", await sha256(clave)).gt("vence", new Date().toISOString()).maybeSingle();
  if (!k) return json({ error: "Clave inválida o vencida" }, 401);

  let b: { pagoId?: string; contentType?: string; base64?: string; reemplazar?: boolean };
  try { b = await req.json(); } catch { return json({ error: "JSON inválido" }, 400); }
  const ext = TIPOS[b.contentType || ""];
  if (!b.pagoId || !b.base64 || !ext) return json({ error: "Faltan pagoId, base64 o un contentType válido" }, 400);
  const bytes = Uint8Array.from(atob(b.base64), c => c.charCodeAt(0));
  if (bytes.length > 10e6) return json({ error: "Pasa de 10 MB" }, 400);

  const { data: p } = await db.from("pagos").select("id, estado, \"comprobanteArchivo\"").eq("id", b.pagoId).maybeSingle();
  if (!p) return json({ error: "No existe ese pago" }, 404);
  if (p.comprobanteArchivo && !b.reemplazar) return json({ error: "Ese pago ya tiene comprobante (mandá reemplazar: true para cambiarlo)" }, 409);

  const path = `${b.pagoId}/${Date.now()}.${ext}`;
  const up = await db.storage.from(BUCKET).upload(path, bytes, { contentType: b.contentType });
  if (up.error) return json({ error: "No se pudo subir: " + up.error.message }, 500);
  const pa = await db.from("pagos").update({ comprobanteArchivo: path, actualizado: new Date().toISOString() }).eq("id", b.pagoId);
  if (pa.error) return json({ error: "Subido pero no se pudo asociar: " + pa.error.message, path }, 500);
  return json({ ok: true, path });
});
