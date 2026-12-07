"""Convert this project's trial notes to a package-free LaTeX fragment."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def escape(text):
    replacements = {
        "\\": r"\textbackslash{}", "&": r"\&", "%": r"\%",
        "$": r"\$", "#": r"\#", "_": r"\_", "{": r"\{",
        "}": r"\}", "~": r"\textasciitilde{}", "^": r"\textasciicircum{}",
    }
    return "".join(replacements.get(c, c) for c in text)


def inline(text):
    # Bold labels are the only inline formatting used in the notes.
    return "".join(
        r"\textbf{" + escape(part) + "}" if i % 2 else escape(part)
        for i, part in enumerate(text.split("**"))
    )


def split_metric(value):
    match = re.fullmatch(r"\s*([^()]+?)\s*\(([^()]+)\)\s*", value)
    return list(match.groups()) if match else [value, "---"]


def convert(source):
    lines = source.splitlines()
    out = ["% Generated from results/trial_notes.md; no extra packages required.",
           r"\begingroup", r"\small", r"\setlength{\tabcolsep}{2pt}"]
    i = 0
    predictor_titles = []
    table_number = 0
    while i < len(lines):
        line = lines[i].strip()
        predictor = re.fullmatch(r"\*\*(.+?) predictors \(5 folds\):\*\*\s*(.+)", line)
        if predictor:
            predictor_titles.append(predictor.groups())
            i += 1
            continue
        if line.startswith("<!--"):
            i += 1
            continue
        if line.startswith("|"):
            table_number += 1
            table = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-+:?", c) for c in cells):
                    if len(cells) != 5:
                        raise ValueError("Expected five columns in trial table")
                    table.append(cells)
                i += 1
            title = "Model predictors"
            if predictor_titles:
                unique_lists = list(dict.fromkeys(values for _, values in predictor_titles))
                title = ("Predictors: " + unique_lists[0] if len(unique_lists) == 1 else
                         "; ".join(response + ": " + values for response, values in predictor_titles))
                predictor_titles = []
            out.extend([r"\begin{table}[htbp]", r"\centering",
                        r"\caption{" + escape(title) + "}",
                        r"\label{tab:trial-" + str(table_number) + "}"])
            table = [["Output", "Validation RMAE", "RMAE SD", "Training adj. R^2",
                      "Adj. R^2 SD", "Largest mean abs. coef. difference", "Coefficient"]] + [
                [row[0], *split_metric(row[1]), *split_metric(row[2]), row[3], row[4]]
                for row in table[1:]
            ]
            out.extend([r"\begin{tabular}{@{}p{.10\linewidth}p{.12\linewidth}p{.10\linewidth}p{.13\linewidth}p{.10\linewidth}p{.21\linewidth}p{.13\linewidth}@{}}", r"\hline"])
            for row_index, row in enumerate(table):
                formatted = [escape(c).replace("R\\textasciicircum{}2", "$R^2$") for c in row]
                out.append(" & ".join(formatted) + r" \\")
                if row_index == 0:
                    out.append(r"\hline")
            out.extend([r"\hline", r"\end{tabular}", r"\end{table}"])
            continue
        if line.startswith("## "):
            out.append(r"\subsection*{" + escape(line[3:]) + "}")
        elif line.startswith("# "):
            out.append(r"\section*{" + escape(line[2:]) + "}")
        elif line.startswith(">"):
            quote = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                quote.append(inline(lines[i].strip()[1:].lstrip()))
                i += 1
            out.extend([r"\begin{quote}", "\n".join(quote), r"\end{quote}"])
            continue
        else:
            out.append(inline(line))
        i += 1
    out.append(r"\endgroup")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    source = ROOT / "results" / "trial_notes.md"
    target = ROOT / "results" / "trial_notes_paste.tex"
    target.write_text(convert(source.read_text(encoding="utf-8-sig")), encoding="utf-8")
    print(f"Created {target}")
