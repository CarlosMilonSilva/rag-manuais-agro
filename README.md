# RAG Manuais Agro

Assistente que responde perguntas sobre **seus próprios documentos** (manuais de máquinas, procedimentos, normas, datasheets) e **cita a fonte** de cada resposta.

Roda **100% no seu computador** com o [Ollama](https://ollama.com): sem custo de API e sem enviar dados para a internet — útil quando os documentos são internos ou contêm dados sujeitos à LGPD.

## Como funciona (RAG — Retrieval-Augmented Generation)

```
documentos/ ──► divide em trechos ──► vetores (nomic-embed-text) ──► indice.json
                                                                        │
pergunta ──► vetor da pergunta ──► busca os 4 trechos mais parecidos ◄──┘
                                          │
                                          ▼
                     llama3.2 responde usando só esses trechos + cita [arquivo, página]
```

1. **Indexar:** os PDFs são lidos página por página, divididos em trechos de ~800 caracteres (com sobreposição) e convertidos em vetores.
2. **Buscar:** a pergunta também vira vetor; o sistema escolhe os trechos mais próximos por similaridade de cosseno.
3. **Responder:** o modelo recebe só esses trechos e é instruído a não inventar e a citar a fonte.

## Cuidados de segurança já incluídos

- **Alucinação:** o modelo só pode usar os trechos e deve dizer quando não encontrou a resposta.
- **Prompt injection:** o prompt manda ignorar instruções escondidas dentro dos documentos.
- **Vazamento de dados:** nada sai do computador; tudo roda no Ollama local.

## Instalação

> **Windows sem linha de comando:** dê dois cliques em `Instalar e verificar.bat`. Uma janela confere e instala o que falta (Python, pacotes, Ollama, modelos) e abre o programa, que indexa os documentos e responde perguntas. Detalhes no [passo a passo de instalação](INSTALACAO.md).

1. Instale o Ollama: https://ollama.com/download
2. Baixe os modelos (uma vez só):
   ```bash
   ollama pull llama3.2
   ollama pull nomic-embed-text
   ```
3. Instale as dependências Python (Python 3.9 ou mais novo):
   ```bash
   pip install -r requirements.txt
   ```

## Uso

1. Coloque seus PDFs, `.txt` ou `.md` na pasta `documentos/`.
2. Crie o índice:
   ```bash
   python rag.py indexar
   ```
3. Pergunte:
   ```bash
   python rag.py perguntar
   ```
   ou uma pergunta só:
   ```bash
   python rag.py perguntar "Qual o intervalo de troca do óleo do motor?"
   ```

Sempre que adicionar documentos, rode `indexar` de novo.

## Próximos passos

- Interface web (Streamlit) ou bot no Telegram/Teams.
- Trocar o índice em JSON por um banco vetorial (Chroma, pgvector) para milhares de documentos.
- Transformar a busca em ferramenta de um agente (function calling / MCP).

## Autor

**Carlos Milon Silva** — IA aplicada, IoT e sistemas embarcados para o agronegócio · Cuiabá-MT
[linkedin.com/in/carlosmilonsilva](https://www.linkedin.com/in/carlosmilonsilva)
