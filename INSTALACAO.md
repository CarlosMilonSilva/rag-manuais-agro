# Instalação no Windows, passo a passo (sem linha de comando)

Tempo estimado: 20 minutos, a maior parte esperando downloads.

## Caminho fácil: o instalador

1. No GitHub, clique no botão verde **Code** → **Download ZIP**. Clique com o botão direito no arquivo baixado → **Extrair tudo**.
2. Dê dois cliques em **`Instalar e verificar.bat`**.
3. Abre uma janela com a lista do que precisa: Python, pacotes, Ollama e os dois modelos. Item verde (✔) está pronto; item vermelho (✘) tem um botão ao lado que resolve.
4. Clique nos botões de cima para baixo. Algumas instalações abrem uma janela preta mostrando o progresso e fecham sozinhas. O Windows pode pedir permissão de administrador.
5. Quando tudo estiver verde, clique em **Abrir o programa**.

Nas próximas vezes, abra direto pelo **`Abrir RAG.bat`**. Se o instalador não funcionar no seu computador, siga o caminho manual abaixo.

## Caminho manual

### 1. Instale o Ollama

1. Baixe em [ollama.com/download](https://ollama.com/download) e instale.
2. Deixe o Ollama aberto: ele fica perto do relógio do Windows.

### 2. Instale o Python

1. Baixe o Python 3.12 em [python.org/downloads](https://www.python.org/downloads/).
2. Na **primeira tela** do instalador, marque **"Add python.exe to PATH"**.
3. Clique em **Install Now**.

### 3. Baixe este projeto

1. No GitHub, clique no botão verde **Code** e depois em **Download ZIP**.
2. Clique com o botão direito no arquivo baixado e escolha **Extrair tudo**.

### 4. Abra o programa

Dê dois cliques em **`Abrir RAG.bat`**. Abre esta janela:

- A parte de cima mostra o que está pronto (✔) e o que falta (✘), com a dica de como resolver.
- Os botões resolvem cada item, na ordem:

| Ordem | Botão | O que faz |
| --- | --- | --- |
| 1 | Instalar pacotes | Instala numpy, pypdf e requests (uma vez só) |
| 2 | Baixar modelos | Baixa `nomic-embed-text` e `llama3.2` no Ollama (cerca de 2,3 GB, uma vez só) |
| 3 | Abrir pasta de documentos | Abre a pasta onde você coloca seus PDFs, .txt ou .md |
| 4 | Indexar documentos | Lê os documentos e cria o índice (repita sempre que trocar os documentos) |
| 5 | Perguntar | Escreva a pergunta e tecle Enter |

O projeto já vem com um manual de exemplo de trator. Teste com:

- "Como fazer a manutenção do trator?" → responde citando o manual.
- "Qual o preço desse trator?" → deve dizer que não encontrou nos documentos, em vez de inventar.

## Se algo der errado

| Problema | Solução |
| --- | --- |
| A janela não abre e aparece "Python nao encontrado" | Refaça o passo 2, marcando "Add python.exe to PATH" |
| ✘ Ollama aberto | Abra o aplicativo Ollama e clique em **Verificar** |
| A primeira resposta demora | Normal: o Ollama carrega o modelo na memória (1 a 3 minutos sem placa de vídeo) |
| Respostas fracas | Use PDFs com texto selecionável; PDFs escaneados como imagem não têm texto para ler |

Prefere a linha de comando? Veja o [README](README.md).
