(() => {
  let worker;

  window.classerPhotoTinyClip = (photo) => new Promise((resolve) => {
    worker ??= new Worker(new URL("tinyclip_worker.js", document.baseURI), {
      type: "module",
    });
    const courant = worker;
    const canal = new MessageChannel();

    function terminer(resultat) {
      clearTimeout(delai);
      courant.removeEventListener("error", echec);
      canal.port1.close();
      resolve(resultat);
    }

    function echec() {
      if (worker === courant) {
        courant.terminate();
        worker = undefined;
      }
      terminer({ erreur: "analyse" });
    }

    const delai = setTimeout(echec, 120000);
    courant.addEventListener("error", echec);
    canal.port1.onmessage = ({ data }) => terminer(data);
    courant.postMessage(photo, [canal.port2]);
  });
})();
