from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent
pages = sorted((root / "gs_rendered").glob("page-*.png"))
out_dir = root / "contact_sheets_gs"
out_dir.mkdir(parents=True, exist_ok=True)

thumb_w = 510
margin = 24
label_h = 34
font = ImageFont.load_default()

for start in range(0, len(pages), 4):
    batch = pages[start:start + 4]
    thumbs = []
    for page in batch:
        image = Image.open(page).convert("RGB")
        height = round(image.height * thumb_w / image.width)
        thumbs.append((page, image.resize((thumb_w, height), Image.Resampling.LANCZOS)))
    cell_h = max(image.height for _, image in thumbs) + label_h
    sheet = Image.new("RGB", (margin * 3 + thumb_w * 2, margin * 3 + cell_h * 2), "white")
    draw = ImageDraw.Draw(sheet)
    for idx, (page, image) in enumerate(thumbs):
        row, col = divmod(idx, 2)
        x = margin + col * (thumb_w + margin)
        y = margin + row * (cell_h + margin)
        page_number = int(page.stem.split("-")[-1])
        draw.text((x, y), f"Page {page_number}", fill="black", font=font)
        sheet.paste(image, (x, y + label_h))
    first = int(batch[0].stem.split("-")[-1])
    last = int(batch[-1].stem.split("-")[-1])
    sheet.save(out_dir / f"pages_{first:02d}_{last:02d}.png")

print(f"Created {len(list(out_dir.glob('*.png')))} contact sheets from {len(pages)} pages.")
