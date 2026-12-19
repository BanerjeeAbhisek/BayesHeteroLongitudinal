from pathlib import Path
from pypdf import PdfReader

root = Path(__file__).resolve().parents[2]
reader = PdfReader(root / "output/pdf/SSM_Project_Recovery_Technical_Dossier.pdf")
out = Path(__file__).resolve().parent / "embedded_tables"
out.mkdir(exist_ok=True)
for page_number in range(31, 35):
    image = reader.pages[page_number - 1].images[0]
    (out / f"page_{page_number}_{image.name}").write_bytes(image.data)
