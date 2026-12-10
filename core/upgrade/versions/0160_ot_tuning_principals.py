"""The OT context and detection tuning agents' principals.

Chains after ``0159_custom_agent_versions``.
"""

from core.upgrade.revision import run_sql

revision = "0160_ot_tuning_principals"
down_revision = "0159_custom_agent_versions"


def upgrade() -> None:
    run_sql(__file__)


def downgrade() -> None:
    raise NotImplementedError(
        "Correl8 schema revisions only run forward; restore instead"
    )
