"""The SIEM search budget, shared by every Correl8 process (#3741)."""

from core.upgrade.revision import run_sql

revision = "0034_siem_searches"
down_revision = "0033_detection_rule_known_name"


def upgrade() -> None:
    run_sql(__file__)


def downgrade() -> None:
    raise NotImplementedError(
        "Correl8 schema revisions only run forward; restore instead"
    )
