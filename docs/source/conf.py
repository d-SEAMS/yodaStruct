import os
import re
import subprocess

_conf_dir = os.path.dirname(os.path.abspath(__file__))
subprocess.check_call(["doxygen", "Doxyfile"], cwd=_conf_dir)

project = "dseams"
# The release string is the version keyword of project() in meson.build.
# meson rewrite writes `version : '...'`; the file is also stored as
# `version: '...'`. The match is the line that starts with that keyword,
# so meson_version is left alone.
with open(os.path.join(_conf_dir, "..", "..", "meson.build"), encoding="utf-8") as _fh:
    release = re.search(r"(?m)^\s*version\s*:\s*'([^']+)'", _fh.read()).group(1)
copyright = "2019--present, d-SEAMS core team"
author = "d-SEAMS core team"

extensions = [
    "breathe",
    "sphinx.ext.intersphinx",
    "sphinx_sitemap",
    "sphinx_design",
    "sphinxcontrib.mermaid",
    "sphinxcontrib.bibtex",
]

bibtex_bibfiles = ["references.bib"]

breathe_projects = {"dseams": "xml"}
breathe_default_project = "dseams"

templates_path = ["_templates"]
exclude_patterns = []
source_suffix = [".rst"]
master_doc = "index"

html_theme = "shibuya"
html_static_path = ["_static"]
html_favicon = "_static/dseams/favicon.ico"
html_css_files = [
    "dseams/dseams-tokens.css",
    "dseams/dseams-family.css",
    "dseams/dseams-shibuya.css",
]
html_js_files = []
html_title = "dseams Lua API | Molecular Simulation Structure Analysis"
html_baseurl = "https://lua.dseams.info/"
sitemap_url_scheme = "{link}"
html_extra_path = ["robots.txt", "../../llms.txt"]

def _source_version():
    # Edit links must name a ref that exists in d-SEAMS/yodaStruct.
    # A local build can set DOCS_EDIT_REF.
    # Pull requests, including forks, use GITHUB_SHA. GITHUB_HEAD_REF
    # is the contributor branch, which is not a branch here, so a blob
    # URL built from it 404s. Push builds publish the site for a branch.
    # A commit-pinned blob does not open GitHub's editor, so a push
    # uses GITHUB_REF_NAME (main or develop, or the tag on a tag push).
    override = os.getenv("DOCS_EDIT_REF")
    if override:
        return override
    if os.getenv("GITHUB_EVENT_NAME") == "pull_request":
        sha = os.getenv("GITHUB_SHA")
        if sha:
            return sha
    ref_name = os.getenv("GITHUB_REF_NAME")
    if ref_name:
        return ref_name
    try:
        return subprocess.check_output(
            ["git", "rev-parse", "HEAD"], text=True, cwd=os.path.join(_conf_dir, "..", "..")
        ).strip()
    except Exception:
        return "main"

html_context = {
    "source_type": "github",
    "source_user": "d-SEAMS",
    "source_repo": "yodaStruct",
    "source_version": _source_version(),
    "source_docs_path": "/docs/source/",
}

# Mermaid: vendored library; diagrams authorable via ``.. mermaid::`` (from Org RST export).
mermaid_version = "11.4.0"
mermaid_use_local = "dseams/mermaid.mjs"
mermaid_init_config = {
    "startOnLoad": False,
    "themeVariables": {"fontFamily": "ui-sans-serif, system-ui, sans-serif"},
}

html_theme_options = {
    "github_url": "https://github.com/d-SEAMS/yodaStruct",
    "accent_color": "blue",
    "dark_code": True,
    "show_ai_links": False,
    "globaltoc_expand_depth": 1,
    "toctree_collapse": True,
    "toctree_maxdepth": 3,
    "toctree_titles_only": True,
}

html_sidebars = {
    "**": [
        "sidebars/localtoc.html",
        "sidebars/edit-this-page.html",
    ],
}

intersphinx_mapping = {
    "python": ("https://docs.python.org/3", None),
    "dseams": ("https://docs.dseams.info", None),
    "pydseams": ("https://python.dseams.info/", None),
}


def _org_file_links_to_html(app, doctree, docname):
    """Point the ``page.rst`` links that ox-rst writes for Org file links at
    the built ``page.html``; Sphinx treats them as external URIs."""
    from docutils import nodes

    for ref in doctree.findall(nodes.reference):
        uri = ref.get("refuri", "")
        if uri.endswith(".rst") and "://" not in uri and not uri.startswith("/"):
            ref["refuri"] = uri[: -len(".rst")] + ".html"


def setup(app):
    app.connect("doctree-resolved", _org_file_links_to_html)
