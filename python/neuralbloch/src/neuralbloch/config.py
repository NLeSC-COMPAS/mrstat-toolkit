from pathlib import Path
from typing import Any
import yaml
from neuralbloch.config_schema import Config


def load_config(config_dir: str | Path) -> Config:
    """Load, merge and validate all YAML configuration files.

    A configuration that does not follow the schema in ``config_schema.py`` raises the
    ``ValidationError`` of pydantic, which lists each wrong key (``data.TR_s``).

    Args:
        config_dir: Directory containing the YAML configuration files.

    Returns:
        The validated ``Config``, with one attribute for each section (``data``,
        ``experiment``, ``model``, ``training``, ``testing``, ``export``).
    """
    config_dir = Path(config_dir)

    raw: dict[str, Any] = {}

    # One file for each section of the schema
    for name in Config.model_fields:
        config_file = config_dir / f"{name}.yaml"
        with config_file.open() as f:
            raw[name] = yaml.safe_load(f)

    config = Config.model_validate(raw)

    # The paths of the RF files are relative to data.yaml. Change them after the
    # validation, because an empty path would become config_dir.
    data = config.data.model_copy(
        update={
            "rf_angle_file": config_dir / config.data.rf_angle_file,
            "rf_phase_file": config_dir / config.data.rf_phase_file,
        }
    )
    return config.model_copy(update={"data": data})
