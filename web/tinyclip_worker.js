const BIBLIOTHEQUE =
  "https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.8.1/dist/transformers.min.js";
const MODELE = "onnx-community/TinyCLIP-ViT-39M-16-Text-19M-YFCC15M-ONNX";
const REVISION = "3db5c5bb7947742868eaa7aa12ea4649f9d4f082";

const categories = new Map([
  ["a pair of long trousers", "Pantalon"],
  ["a pair of denim jeans", "Pantalon"],
  ["a pair of long pants", "Pantalon"],
  ["a pair of full-length pants", "Pantalon"],
  ["a pair of shorts", "Short"],
  ["a pair of cargo shorts", "Short"],
  ["a pair of knee-length shorts", "Short"],
  ["a pair of short pants", "Short"],
  ["a t-shirt", "Haut"],
  ["a button-up shirt", "Haut"],
  ["a sweater", "Haut"],
  ["a jacket", "Haut"],
  ["a dress", null],
  ["a skirt", null],
  ["a pair of shoes", null],
  ["an item that is not clothing", null],
]);

let modele;

async function chargerModele() {
  const { env, pipeline, RawImage } = await import(BIBLIOTHEQUE);
  env.allowLocalModels = false;
  env.backends.onnx.wasm.numThreads = 1;

  const classer = await pipeline("zero-shot-image-classification", MODELE, {
    revision: REVISION,
    device: "wasm",
    dtype: "q8",
  });

  return { classer, RawImage };
}

self.addEventListener("message", async ({ data: octets, ports: [reponse] }) => {
  try {
    modele ??= chargerModele().catch((erreur) => {
      modele = undefined;
      throw erreur;
    });
    const { classer, RawImage } = await modele;
    const photo = await RawImage.fromBlob(new Blob([octets]));
    const [meilleur] = await classer(photo, Array.from(categories.keys()));
    reponse.postMessage({ categorie: categories.get(meilleur?.label) ?? null });
  } catch (erreur) {
    console.error("TinyCLIP", erreur);
    reponse.postMessage({ erreur: "analyse" });
  } finally {
    reponse.close();
  }
});
