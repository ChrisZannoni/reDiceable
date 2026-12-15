"""Regenerate the repository QR code used on About/Backup."""
from pathlib import Path
import qrcode
URL = 'https://github.com/ChrisZannoni/reDiceable'
qr = qrcode.QRCode(error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=10, border=4)
qr.add_data(URL)
qr.make(fit=True)
qr.make_image(fill_color='black', back_color='white').save(Path(__file__).with_name('github-qr.png'))
