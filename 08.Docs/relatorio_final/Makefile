# Relatório técnico final: pdflatex em 3 passadas (sumário e referências cruzadas).
#   make pdf      gera o PDF; número ainda não medido aparece em vermelho
#   make lacunas  lista os números que faltam
#   make final    gera o PDF e recusa se faltar algum número
DOC  := relatorio_final
TEX  := pdflatex -interaction=nonstopmode -halt-on-error
SRC  := $(DOC).tex numeros.tex
FIGS := $(wildcard figuras/*.png) $(wildcard ../../07.Synthesis/figuras/*.png)

.PHONY: pdf final lacunas clean

pdf: $(DOC).pdf

$(DOC).pdf: $(SRC) $(FIGS)
	$(TEX) $(DOC).tex >/dev/null
	$(TEX) $(DOC).tex >/dev/null
	$(TEX) $(DOC).tex >/dev/null
	@grep -E "undefined|multiply defined" $(DOC).log && exit 1 || echo "OK: $(DOC).pdf"

lacunas:
	@grep -nE "[\\]falta\{" $(SRC) | grep -v "newcommand{.falta}" || echo "LACUNAS: 0"

final:
	@! grep -nE "[\\]falta\{" $(SRC) | grep -v "newcommand{.falta}" || (echo "FALTAM NUMEROS"; exit 1)
	@$(MAKE) --no-print-directory pdf

clean:
	rm -f $(DOC).aux $(DOC).log $(DOC).out $(DOC).toc $(DOC).lof $(DOC).lot
