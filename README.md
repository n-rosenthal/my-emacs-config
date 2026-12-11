# my-emacs-config

Minha configuração do Emacs, dividida em módulos e voltada a **org-mode, org-roam e programação**. Também guarda notas em `docs/` sobre como configurar o org-mode para relatórios, LaTeX e R.

## Estrutura

| Arquivo | O que configura |
|---|---|
| `init.el` | Ponto de entrada: ajustes de inicialização, gerenciador de pacotes [Elpaca](https://github.com/progfolio/elpaca) com `use-package`, carga dos módulos e padrões sensatos (indentação, backups, histórico, `winner-mode` etc.) |
| `modules/my-ui.el` | Tema (doom-themes), modeline (doom-modeline), ícones (nerd-icons), fonte (JetBrains Mono, 13 pt) e dashboard |
| `modules/my-org.el` | Org-mode (agenda, captura, blocos de código), org-superstar, visual-fill-column, org-roam (com dailies) e org-roam-ui |
| `modules/my-completion.el` | Vertico, Orderless, Marginalia, Consult, Embark, Corfu e Cape |
| `modules/my-help.el` | which-key, helpful e flycheck |
| `modules/my-coding.el` | lsp-mode e lsp-ui (Python, JS, TypeScript), treesit-auto, projectile, consult-projectile e vterm |
| `modules/my-misc.el` | rainbow-delimiters, hl-todo, super-save, expand-region, drag-stuff e ibuffer |

## Documentação (`docs/`)

- `criando-relatorios-bonitos-com-org-mode.org` (e a versão em PDF): exportação de relatórios com org-mode e LaTeX;
- `extendendo-todo-keywords.org`: como ciclar e acrescentar estados `TODO`;
- `integrando-R-e-ggplot2-ao-org-mode.org`: R e ggplot2 via ESS e Babel;
- `latex-preview-em-org-mode.org`: *preview* de fragmentos LaTeX.

## Instalação

1. Faça backup do seu `~/.emacs.d` atual.
2. Clone este repositório como diretório de configuração:

   ```bash
   git clone https://github.com/n-rosenthal/my-emacs-config.git ~/.emacs.d
   ```

3. Abra o Emacs. Na primeira execução o Elpaca baixa e compila os pacotes, o que pode demorar. É preciso ter `git` instalado.

**Requisitos e premissas**

- Emacs recente com suporte a *tree-sitter* (o `treesit-auto` depende disso) e, de preferência, compilação nativa.
- A fonte [JetBrains Mono](https://www.jetbrains.com/lp/mono/) e as fontes de `nerd-icons` (rode `M-x nerd-icons-install-fonts` uma vez).
- Os arquivos do org-mode ficam fora do repositório e a configuração assume estes caminhos: `~/org/` (com `inbox.org`, `meetings.org`, `reading.org` e `someday.org`), `~/org/roam/` (org-roam) e `~/org/journal/` (dailies). Crie-os ou ajuste `modules/my-org.el`.
- Servidores de linguagem para o `lsp-mode` (por exemplo, para Python e TypeScript) instalados à parte.

## Problema conhecido

O `init.el` carrega dois módulos que **não estão neste repositório**: `my-keybindings` e `my-definitions`. Sem eles, o Emacs mostra um erro de `require` na inicialização, depois de carregar o que vem antes (`my-ui` e `my-org`) mas sem chegar aos módulos seguintes. Para usar a configuração:

- adicione os dois arquivos em `modules/`, ou
- troque as duas linhas por `(require 'my-keybindings nil t)` e `(require 'my-definitions nil t)`, que ignoram o módulo ausente.

## Licença

GPL-3.0. Veja [`LICENSE`](LICENSE).
