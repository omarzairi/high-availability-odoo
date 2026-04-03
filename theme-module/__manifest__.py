{
    "name": "FLY Theme",
    "version": "17.0.1.0.0",
    "category": "Themes",
    "summary": "FLY brand colors — teal green and dark accents",
    "author": "FLY",
    "license": "LGPL-3",
    "depends": ["web"],
    "assets": {
        "web.assets_backend": [
            "fly_theme/static/src/scss/fly_variables.scss",
            "fly_theme/static/src/scss/fly_backend.scss",
        ],
        "web.assets_frontend": [
            "fly_theme/static/src/scss/fly_variables.scss",
            "fly_theme/static/src/scss/fly_login.scss",
        ],
    },
    "installable": True,
    "auto_install": False,
}
