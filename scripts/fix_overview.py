
# Fix the HTML title and insert the hero image for the overview report.
#
# Purpose:
#   1. Correct Quarto's generated HTML title.
#   2. Insert the hero image immediately before the Quarto title block.
#
# Auto-run during site rendering via _quarto.yml post-render.

from pathlib import Path
import re

# Rendered overview page
html_file = Path("docs/reports/overview.html")

# Hero markup
hero_file = Path("reports/hero.html")

if not html_file.exists():
    raise FileNotFoundError(f"Rendered HTML not found: {html_file}")

if not hero_file.exists():
    raise FileNotFoundError(f"Hero HTML not found: {hero_file}")

html = html_file.read_text(encoding="utf-8")
hero = hero_file.read_text(encoding="utf-8").strip()

# ---------------------------------------------------------
# 1. Fix HTML title
# ---------------------------------------------------------

html, title_count = re.subn(
    r"<title>.*?</title>",
    "<title>Capital Complaints – How Quickly Does Washington, D.C., Answer the Call?</title>",
    html,
    count=1,
)

if title_count:
    print("Fixed overview HTML title.")
else:
    raise RuntimeError("Could not find HTML title tag.")

# ---------------------------------------------------------
# 2. Insert hero image above Quarto title block
# ---------------------------------------------------------

if "capital_complaints_hero.png" in html:
    print("Hero image already present; skipping insertion.")
else:
    pattern = (
        r'<header\b'
        r'(?=[^>]*\bid=["\']title-block-header["\'])'
        r'[^>]*>'
    )

    html, hero_count = re.subn(
        pattern,
        lambda match: hero + "\n\n" + match.group(0),
        html,
        count=1,
    )

    if hero_count:
        print("Inserted hero image above the title block.")
    else:
        raise RuntimeError(
            "Could not find Quarto title-block-header in rendered HTML."
        )

# ---------------------------------------------------------
# 3. Write updated HTML
# ---------------------------------------------------------

html_file.write_text(html, encoding="utf-8")
print(f"Updated: {html_file}")
