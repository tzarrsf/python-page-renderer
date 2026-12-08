"""
Rendered page fetcher service.
Provides HTTP endpoint to fetch and render HTML from URLs using Playwright.
"""

from flask import Flask, request, jsonify
from playwright.sync_api import sync_playwright
from urllib.parse import unquote
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import logging
import sys
import json
import re

app = Flask(__name__)
logger = logging.getLogger(__name__)

executor = ThreadPoolExecutor(max_workers=4)
debug_mode = False

def dump_html(url, html, page):
    """Write rendered HTML, screenshot, and ARIA snapshot to debug_artifacts folder with sanitized URL as filename."""
    dump_dir = Path("debug_artifacts")
    dump_dir.mkdir(exist_ok=True)

    # Sanitize URL for use as filename
    sanitized = re.sub(r'[^\w\-._~]', '_', url)[:200]

    # Save HTML
    html_filepath = dump_dir / f"{sanitized}.html"
    with open(html_filepath, 'w', encoding='utf-8') as f:
        f.write(html)
    logger.info(f"💾 HTML dump saved to {html_filepath}")

    # Take and save screenshot
    screenshot_filepath = dump_dir / f"{sanitized}.png"
    page.screenshot(path=str(screenshot_filepath), full_page=True)
    logger.info(f"📸 Screenshot saved to {screenshot_filepath}")

    # Save ARIA snapshot
    aria_snapshot = page.accessibility.snapshot()
    aria_filepath = dump_dir / f"{sanitized}.json"
    with open(aria_filepath, 'w', encoding='utf-8') as f:
        json.dump(aria_snapshot, f, indent=2)
    logger.info(f"♿ ARIA snapshot saved to {aria_filepath}")

def fetch_rendered_html(url: str) -> dict:
    """
    Fetch a URL and return the rendered HTML.

    Args:
        url: The URL to fetch

    Returns:
        dict with 'html' key containing the rendered HTML, or 'error' on failure
    """
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            page = browser.new_page()

            try:
                page.goto(url, wait_until='networkidle')
                html = page.content()

                if debug_mode:
                    dump_html(url, html, page)

                browser.close()
                return {'html': html, 'status': 200}
            except Exception as e:
                browser.close()
                return {
                    'error': f'Failed to render page: {str(e)}',
                    'status': 500
                }
    except Exception as e:
        return {
            'error': f'Browser error: {str(e)}',
            'status': 500
        }


@app.route('/getRenderedHtmlViaPython', methods=['GET'])
def getRenderedHtmlViaPython():
    """
    GET endpoint to fetch and render HTML.

    Query parameters:
        url: The URL to fetch and render (URL-encoded)

    Returns:
        JSON with 'html' key on success, or 'error' on failure
    """
    url = request.args.get('url')

    if not url:
        return jsonify({'error': 'Missing url parameter'}), 400

    try:
        url = unquote(url)
    except Exception as e:
        return jsonify({'error': f'Invalid URL encoding: {str(e)}'}), 400

    result = fetch_rendered_html(url)

    if 'error' in result:
        return jsonify(result), result.get('status', 500)

    return jsonify(result), 200


@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint."""
    return jsonify({'status': 'ok'}), 200


if __name__ == '__main__':
    debug_mode = '--debug' in sys.argv
    logging.basicConfig(level=logging.INFO)

    if debug_mode:
        logger.info('Starting rendered page fetcher service on http://localhost:3000 (DEBUG MODE enabled)')
        logger.info('Debug artifacts will be saved to debug_artifacts/ folder')
    else:
        logger.info('Starting rendered page fetcher service on http://localhost:3000')

    app.run(host='127.0.0.1', port=3000, debug=False, threaded=True)
