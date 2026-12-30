"""
RAG Manuais Agro — janela gráfica.

Abre com dois cliques em "Abrir RAG.bat" (Windows) ou: python rag_gui.py
Faz tudo pela janela: verifica o ambiente, instala os pacotes, baixa os modelos,
indexa os documentos e responde perguntas.

Autor: Carlos Milon Silva — github.com/CarlosMilonSilva
"""
import contextlib
import importlib
import importlib.util
import json
import os
import queue
import subprocess
import sys
import threading
import tkinter as tk
import urllib.request
from pathlib import Path
from tkinter import scrolledtext, ttk

PASTA = Path(__file__).resolve().parent
os.chdir(PASTA)  # rag.py usa caminhos relativos (documentos/, indice.json)

OLLAMA = "http://localhost:11434"
PACOTES = ["numpy", "pypdf", "requests"]
MODELOS = ["nomic-embed-text", "llama3.2"]
OK, FALHA = "\u2714", "\u2718"


# ---------- verificações ----------
def ollama_json(caminho, dados=None, timeout=3):
    corpo = json.dumps(dados).encode() if dados is not None else None
    req = urllib.request.Request(OLLAMA + caminho, data=corpo,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


def verificar():
    """Devolve lista de (ok, item, dica)."""
    itens = []
    v = sys.version_info
    itens.append((v >= (3, 9), f"Python {v.major}.{v.minor}",
                  "Instale o Python 3.12 em python.org/downloads"))
    faltam = [p for p in PACOTES if importlib.util.find_spec(p) is None]
    itens.append((not faltam, "Pacotes Python (numpy, pypdf, requests)",
                  "Clique em 'Instalar pacotes'" if faltam else ""))
    try:
        tags = ollama_json("/api/tags")
        itens.append((True, "Ollama aberto", ""))
        instalados = {m["name"].split(":")[0] for m in tags.get("models", [])}
        for m in MODELOS:
            itens.append((m in instalados, f"Modelo {m}", "Clique em 'Baixar modelos'"))
    except Exception:
        itens.append((False, "Ollama aberto", "Abra o aplicativo Ollama e verifique de novo"))
    docs = PASTA / "documentos"
    tem_docs = docs.exists() and any(a.suffix.lower() in (".pdf", ".txt", ".md")
                                     and a.name != "LEIA-ME.md" for a in docs.iterdir())
    itens.append((tem_docs, "Documentos na pasta 'documentos'",
                  "Clique em 'Abrir pasta de documentos' e coloque PDFs ou .txt"))
    itens.append(((PASTA / "indice.json").exists(), "Índice criado",
                  "Clique em 'Indexar documentos'"))
    return itens


# ---------- janela ----------
class App:
    def __init__(self, raiz):
        self.raiz = raiz
        self.fila = queue.Queue()
        self.ocupado = False
        raiz.title("RAG Manuais Agro")
        raiz.geometry("820x640")
        raiz.minsize(640, 480)

        topo = ttk.Frame(raiz, padding=10)
        topo.pack(fill="x")
        ttk.Label(topo, text="Ambiente", font=("Segoe UI", 11, "bold")).pack(anchor="w")
        self.quadro_status = ttk.Frame(topo)
        self.quadro_status.pack(fill="x", pady=(4, 8))

        botoes = ttk.Frame(topo)
        botoes.pack(fill="x")
        for texto, acao in [("Verificar", self.atualizar_status),
                            ("Instalar pacotes", self.instalar_pacotes),
                            ("Baixar modelos", self.baixar_modelos),
                            ("Abrir pasta de documentos", self.abrir_documentos),
                            ("Indexar documentos", self.indexar)]:
            ttk.Button(botoes, text=texto, command=acao).pack(side="left", padx=(0, 6))

        meio = ttk.Frame(raiz, padding=(10, 0))
        meio.pack(fill="x")
        ttk.Label(meio, text="Pergunta", font=("Segoe UI", 11, "bold")).pack(anchor="w", pady=(6, 2))
        linha = ttk.Frame(meio)
        linha.pack(fill="x")
        self.pergunta = ttk.Entry(linha, font=("Segoe UI", 11))
        self.pergunta.pack(side="left", fill="x", expand=True)
        self.pergunta.bind("<Return>", lambda e: self.perguntar())
        ttk.Button(linha, text="Perguntar", command=self.perguntar).pack(side="left", padx=(6, 0))

        self.saida = scrolledtext.ScrolledText(raiz, wrap="word", font=("Segoe UI", 10))
        self.saida.pack(fill="both", expand=True, padx=10, pady=10)
        self.saida.configure(state="disabled")

        self.atualizar_status()
        self.raiz.after(100, self.ler_fila)

    # --- saída e tarefas em segundo plano ---
    def escrever(self, texto):
        self.fila.put(texto)

    def ler_fila(self):
        while not self.fila.empty():
            item = self.fila.get()
            if item is None:
                self.atualizar_status()
                continue
            self.saida.configure(state="normal")
            self.saida.insert("end", item)
            self.saida.see("end")
            self.saida.configure(state="disabled")
        self.raiz.after(100, self.ler_fila)

    def em_segundo_plano(self, tarefa):
        if self.ocupado:
            self.escrever("\nAguarde a tarefa atual terminar.\n")
            return
        self.ocupado = True

        def rodar():
            try:
                tarefa()
            except SystemExit as e:
                self.escrever(f"\n{e}\n")
            except Exception as e:  # mostra o erro na janela em vez de fechar
                self.escrever(f"\nErro: {e}\n")
            finally:
                self.ocupado = False
                self.fila.put(None)  # pede para atualizar o status
        threading.Thread(target=rodar, daemon=True).start()

    def atualizar_status(self):
        for w in self.quadro_status.winfo_children():
            w.destroy()
        for ok, item, dica in verificar():
            cor = "#1b7f3b" if ok else "#b3261e"
            texto = f"{OK if ok else FALHA}  {item}" + ("" if ok or not dica else f"  —  {dica}")
            tk.Label(self.quadro_status, text=texto, fg=cor, anchor="w",
                     font=("Segoe UI", 10)).pack(fill="x")

    # --- ações ---
    def instalar_pacotes(self):
        def tarefa():
            self.escrever("Instalando pacotes Python...\n")
            cmd = [sys.executable, "-m", "pip", "install", "-r", "requirements.txt"]
            proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            for linha in proc.stdout:
                self.escrever(linha)
            proc.wait()
            importlib.invalidate_caches()
            self.escrever("Pacotes instalados.\n" if proc.returncode == 0 else "A instalação falhou.\n")
        self.em_segundo_plano(tarefa)

    def baixar_modelos(self):
        def tarefa():
            for m in MODELOS:
                self.escrever(f"Baixando {m} (pode levar alguns minutos)...\n")
                ollama_json("/api/pull", {"model": m, "stream": False}, timeout=3600)
                self.escrever(f"{m} pronto.\n")
        self.em_segundo_plano(tarefa)

    def abrir_documentos(self):
        (PASTA / "documentos").mkdir(exist_ok=True)
        os.startfile(PASTA / "documentos") if os.name == "nt" else \
            subprocess.Popen(["xdg-open", str(PASTA / "documentos")])

    def indexar(self):
        def tarefa():
            rag = importlib.import_module("rag")

            class Escritor:
                def write(_, s): self.escrever(s)
                def flush(_): pass
            with contextlib.redirect_stdout(Escritor()):
                rag.indexar()
        self.em_segundo_plano(tarefa)

    def perguntar(self):
        texto = self.pergunta.get().strip()
        if not texto:
            return

        def tarefa():
            rag = importlib.import_module("rag")
            import numpy as np
            if not Path("indice.json").exists():
                raise SystemExit("Índice não encontrado. Clique em 'Indexar documentos'.")
            trechos = json.loads(Path("indice.json").read_text(encoding="utf-8"))
            matriz = np.array([t["vetor"] for t in trechos], dtype=np.float32)
            matriz /= np.linalg.norm(matriz, axis=1, keepdims=True) + 1e-9
            self.escrever(f"\nPergunta: {texto}\nPensando...\n")
            resposta, fontes = rag.responder(texto, trechos, matriz)
            self.escrever(f"\n{resposta}\n\nTrechos consultados: {fontes}\n"
                          + "-" * 60 + "\n")
        self.em_segundo_plano(tarefa)


if __name__ == "__main__":
    raiz = tk.Tk()
    App(raiz)
    raiz.mainloop()
